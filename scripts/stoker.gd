class_name Stoker
extends Enemy
## A boiler droid that balances on one fat wheel and spits hot coals.
## It keeps its distance. Its furnace glows white as it takes aim, which is the warning, then it fires a burst.
## Then it has burnt itself out: it sags, goes dark and vents for a moment, which is the time to hit it.
## Get too close while it is hot and it swells up and blasts steam all round, which can't be absorbed.
## It is too heavy for him to lift until his core is stronger.

@export_group("Movement")
@export var roll_speed := 95.0
## It backs away from him inside the first distance, and comes closer outside the second.
@export var too_near := 85.0
@export var too_far := 165.0
@export_group("Attacks")
@export var aim_time := 0.7
## It stops following him this long before it fires, so moving late makes it miss.
@export var lock_time := 0.16
@export var coals := 3
@export var coal_gap := 0.36
@export var coal_speed := 175.0
@export var steam_range := 30.0
@export var steam_windup := 0.45
## Time between attacks.
@export var reload_time := 0.9
## How long it is burnt out after a burst.
## Hitting it doesn't wake it early.
@export var tired_time := 2.1

const STEAM := Color(0.9, 0.94, 0.95, 0.85)
## Match PIVOT and LENGTH in tools/stoker.py.
const PIVOT := Vector2(5, -19)
const SPOUT := 13.0
const STEEPEST := PI / 3.0

var _angle := 0.0
var _roll := 0.0
var _fired := 0
## Time left until its furnace is lit again.
var _burnt := 0.0
var _steam_timer := 0.0


func _init() -> void:
	max_health = 15.0
	sight = 230.0
	prowl_speed = 24.0
	stun_time = 0.3
	knock_share = 0.85
	core_needs = 2


func _setup() -> void:
	folder = "stoker"
	sheets = ["roll", "alert", "aim", "fire", "swell", "steam", "cool", "hurt", "strain", "held", "death"]
	frame_size = Vector2i(48, 40)
	rows = 9
	body_size = Vector2(18, 29)
	spray_color = Color(1.0, 0.68, 0.34, 0.95)


## Its own coal, knocked back, puts its furnace out.
func choke() -> void:
	if state != State.DEAD and not _steadfast():
		_burnt = tired_time


func _steadfast() -> bool:
	return state == State.WINDUP or state == State.STEAM


## The angle of the spout that points at him, as if facing right. Up is negative.
func _angle_to_him() -> float:
	if not is_instance_valid(_player):
		return 0.0
	var away: Vector2 = _player.global_position + Vector2(0, -12) - (global_position + Vector2(PIVOT.x * facing, PIVOT.y))
	return clampf(Vector2(absf(away.x), away.y).angle(), -STEEPEST, STEEPEST)


func _muzzle() -> Vector2:
	return global_position + Vector2(PIVOT.x * facing, PIVOT.y) + Vector2(cos(_angle) * facing, sin(_angle)) * SPOUT


func _physics_process(delta: float) -> void:
	_burnt = maxf(_burnt - delta, 0.0)
	super(delta)


func _burn_out() -> void:
	_burnt = tired_time
	_go(State.TIRED)


func _think(delta: float) -> void:
	match state:
		State.ALERT:
			_slow(500.0, delta)
			if _time > 0.45:
				_go(State.CHASE)
		State.CHASE:
			_keep_distance(delta)
		State.AIM:
			_slow(500.0, delta)
			_face_him_if(_time < aim_time - lock_time)
			if _time < aim_time - lock_time:
				_angle = lerp_angle(_angle, _angle_to_him(), 1.0 - exp(-10.0 * delta))
			elif fmod(_time, 0.05) < delta:
				_specks.add(_muzzle(), Vector2.from_angle(randf() * TAU) * 30.0, spray_color, 0.25, 0.0, 1.0)
			if _time >= aim_time:
				_fired = 0
				_go(State.FIRE)
		State.FIRE:
			_slow(300.0, delta)
			if _fired < coals and _time >= _fired * coal_gap:
				_shoot()
			elif _fired < coals:
				# It follows him a little between shots.
				_angle = move_toward(_angle, _angle_to_him(), 0.5 * delta)
			elif _time > coals * coal_gap - 0.1:
				_burn_out()
		State.WINDUP:
			_slow(700.0, delta)
			if _time >= steam_windup:
				_landed_blow = false
				_puff()
				_go(State.STEAM)
		State.STEAM:
			_slow(500.0, delta)
			if _time < 0.2:
				_strike(Rect2(-steam_range - 2.0, -30, (steam_range + 2.0) * 2.0, 32))
			elif _time > 0.4:
				_burn_out()
		State.TIRED:
			_slow(400.0, delta)
			_angle = move_toward(_angle, 0.0, 2.0 * delta)
			_steam_timer -= delta
			if _steam_timer <= 0.0:
				_steam_timer = 0.07
				_specks.add(global_position + Vector2(randf_range(-9, 9), -28), Vector2(randf_range(-8, 8), randf_range(-50, -25)), STEAM, 0.7, 0.0, 2.0)
			if _burnt == 0.0:
				_go(State.CHASE)


func _face_him_if(yes: bool) -> void:
	if yes:
		_face_him()


func _keep_distance(delta: float) -> void:
	if not is_instance_valid(_player) or _player.dead or global_position.distance_to(_player.global_position) > lose_sight:
		_home = global_position
		_go(State.PROWL)
		return
	_face_him()
	var away: Vector2 = _player.global_position - global_position
	_angle = lerp_angle(_angle, _angle_to_him(), 1.0 - exp(-6.0 * delta))
	if absf(away.x) < steam_range and absf(away.y) < 34.0 and _time > 0.2:
		_go(State.WINDUP)
		return
	var sees := _sees_him()
	if _time > reload_time and sees and is_on_floor():
		_go(State.AIM)
		return
	var way := 0
	if absf(away.x) < too_near:
		way = -facing
	elif absf(away.x) > too_far or not sees:
		way = facing
	if way != 0 and _can_go(way, 30.0):
		velocity.x = move_toward(velocity.x, way * roll_speed, 420.0 * delta)
	else:
		_slow(400.0, delta)


func _shoot() -> void:
	_fired += 1
	var way := Vector2(cos(_angle) * facing, sin(_angle))
	add_sibling(Coal.fire(_muzzle(), way * coal_speed, damage, self))
	velocity.x = -facing * 45.0
	for i in 7:
		_specks.add(_muzzle(), (way + Vector2.from_angle(randf() * TAU) * 0.6) * randf_range(30, 90), spray_color, 0.3, 0.0, 2.0)
	for i in 3:
		_specks.add(global_position + Vector2(-6.0 * facing, -36), Vector2(randf_range(-10, 10), randf_range(-60, -30)), STEAM, 0.6, 0.0, 2.0)


func _puff() -> void:
	for i in 44:
		var way := Vector2.from_angle(randf() * TAU)
		_specks.add(global_position + Vector2(way.x * 10.0, -14.0 + way.y * 10.0), way * Vector2(randf_range(60, 150), randf_range(30, 90)), STEAM, 0.5, 0.0, 3.0)


func _recover() -> void:
	if _burnt > 0.0:
		_hits = 0
		_go(State.TIRED)
	elif _hits >= patience:
		# Hit too often, it lets off steam.
		_hits = 0
		_go(State.WINDUP)
	else:
		_go(State.CHASE)


## It bursts, and its wheel comes off. The wheel can be picked up and thrown.
func _on_death() -> void:
	for i in 26:
		_specks.add(global_position + Vector2(0, -18), Vector2.from_angle(randf() * TAU) * randf_range(30, 160), spray_color if i % 3 else STEAM, 0.6, 0.0, 2.0)
	if is_instance_valid(_player):
		_player.get_node("Camera").shake(3.0)
	var wheel := CoreObject.new()
	wheel.kind = CoreObject.Kind.BALL
	wheel.size = 13.0
	wheel.weight = 2.0
	wheel.position = position + Vector2(0, -7)
	_add_wheel.call_deferred(wheel, -facing)


func _add_wheel(wheel: CoreObject, way: int) -> void:
	add_sibling(wheel)
	wheel.linear_velocity = Vector2(way * 90.0, -150.0)
	wheel.angular_velocity = way * 12.0
	get_tree().create_timer(9.0).timeout.connect(func() -> void:
		if is_instance_valid(wheel):
			wheel.queue_free())


func _pose(delta: float) -> Array:
	_roll = fposmod(_roll + velocity.x * facing * delta * 0.3, 4.0)
	var row := clampi(roundi(rad_to_deg(_angle) / 15.0) + 4, 0, 8)
	match state:
		State.ALERT:
			return ["alert", 0 if _time < 0.14 else 1, row, 0.0, 0.0]
		State.AIM:
			var hot := _time > aim_time - lock_time - 0.14
			return ["aim", int(hot), row, 0.0, float(int(_time * 40.0) % 2) if hot else 0.0]
		State.FIRE:
			return ["fire", 0 if _time - (_fired - 1) * coal_gap < 0.08 else 1, row, 0.0, 0.0]
		State.WINDUP:
			return ["swell", 0 if _time < steam_windup * 0.5 else 1, row, 0.0, float(int(_time * 40.0) % 2)]
		State.STEAM:
			return ["steam", 0 if _time < 0.16 else 1, row, 0.0, 0.0]
		State.TIRED:
			return ["cool", int(_time * 5.0) % 2, row, 0.0, 0.0]
		State.STAGGER:
			if _straining > 0.0:
				return ["strain", int(_time * 18.0) % 2, row, 0.0, float(int(_time * 40.0) % 2)]
			return ["hurt", 0, row, 0.0, float(int(_time * 40.0) % 2)]
		State.HELD:
			return ["held", int(_time * 8.0) % 2, row, 0.0, 0.0]
		State.THROWN:
			return ["held" if not is_on_floor() else "hurt", 0, row, clampf(velocity.x / 400.0, -0.8, 0.8) if not is_on_floor() else 0.0, 0.0]
		State.DEAD:
			return ["death", clampi(int(_time / 0.14), 0, 3), row, 0.0, 0.0]
	return ["roll", int(_roll), row, 0.0, 0.0]
