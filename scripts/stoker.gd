class_name Stoker
extends Enemy
## A boiler droid that balances on one fat wheel and spits hot coals.
## It keeps its distance. Its furnace glows white as it takes aim, which is the warning, then it fires a burst.
## Then it has burnt itself out: it sags, goes dark and vents for a moment, which is the time to hit it.
## Get too close while it is hot and it swells up and blasts steam all round, which can't be absorbed.
## Its attacks go round in turn: a burst, one big yellow coal, a burst, then a red overload. For that it rolls in close, and
## its furnace bursts over a wide area. He can't dodge that, only get away.
## The steam is an orange attack.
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
## The big coal.
@export var heavy_aim := 1.0
@export var heavy_speed := 190.0
## The overload.
@export var overload_time := 1.5
@export var overload_range := 92.0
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
## Attacks made so far, which decides the next.
var _turn := 0
var _heavy := false
var _wrecked := false
var _zone: DangerZone


func _init() -> void:
	max_health = 15.0
	sight = 230.0
	prowl_speed = 24.0
	stun_time = 0.3
	knock_share = 0.85
	core_needs = 2


func _setup() -> void:
	folder = "stoker"
	living = false
	weaknesses = {Elements.ELECTRIC: 1.5, Elements.PLASMA: 1.5, Elements.STORM: 1.5}
	sheets = ["roll", "alert", "aim", "fire", "swell", "steam", "cool", "hurt", "strain", "held", "death"]
	frame_size = Vector2i(48, 40)
	rows = 9
	body_size = Vector2(18, 29)
	spray_color = Color(1.0, 0.68, 0.34, 0.95)


## Its own coal, knocked back, puts its furnace out.
func choke() -> void:
	if state != State.DEAD and not unstoppable():
		_burnt = tired_time


## Water puts its furnace out too.
func feel(kind: StringName) -> void:
	super(kind)
	if kind == Elements.WATER and state != State.DEAD and not unstoppable() and _burnt < 0.5:
		_burn_out()


func reset() -> void:
	super()
	_turn = 0
	_burnt = 0.0
	_wrecked = false


## The angle of the spout that points at him, as if facing right. Up is negative.
func _angle_to_him() -> float:
	if not is_instance_valid(_player):
		return 0.0
	var away: Vector2 = _player.global_position + Vector2(0, -12) - (global_position + Vector2(PIVOT.x * facing, PIVOT.y))
	return clampf(Vector2(absf(away.x), away.y).angle(), -STEEPEST, STEEPEST)


func _muzzle() -> Vector2:
	return global_position + Vector2(PIVOT.x * facing, PIVOT.y) + Vector2(cos(_angle) * facing, sin(_angle)) * SPOUT


func _physics_process(delta: float) -> void:
	_burnt = maxf(_burnt - delta * pace(), 0.0)
	super(delta)
	_sprite.visible = not _wrecked
	if state != State.OVERLOAD and is_instance_valid(_zone) and _zone.blast <= 0.0:
		_zone.queue_free()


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
			var aiming := heavy_aim if _heavy else aim_time
			_face_him_if(_time < aiming - lock_time)
			if _time < aiming - lock_time:
				_angle = lerp_angle(_angle, _angle_to_him(), 1.0 - exp(-10.0 * delta))
			elif fmod(_time, 0.05) < delta:
				_specks.add(_muzzle(), Vector2.from_angle(randf() * TAU) * 30.0, spray_color, 0.25, 0.0, 1.0)
			if _time >= aiming:
				_fired = 0
				_carry_on(State.FIRE)
		State.FIRE:
			_slow(300.0, delta)
			var shots := 1 if _heavy else coals
			if _fired < shots and _time >= _fired * coal_gap:
				_shoot()
			elif _fired < shots:
				# It follows him a little between shots.
				_angle = move_toward(_angle, _angle_to_him(), 0.5 * delta)
			elif _time > shots * coal_gap - 0.1:
				_burn_out()
		State.WINDUP:
			_slow(700.0, delta)
			if _time >= steam_windup:
				_landed_blow = false
				_puff()
				_carry_on(State.STEAM)
		State.STEAM:
			_slow(500.0, delta)
			if _time < 0.2:
				_strike(Rect2(-steam_range - 2.0, -30, (steam_range + 2.0) * 2.0, 32))
			elif _time > 0.4:
				_burn_out()
		State.OVERLOAD:
			_slow(500.0, delta)
			if is_instance_valid(_zone):
				_zone.built = _time / overload_time
			if fmod(_time, 0.06) < delta:
				# Embers are sucked in as it builds.
				var way := Vector2.from_angle(randf() * TAU)
				_specks.add(global_position + Vector2(0, -15) + way * 44.0, -way * 90.0, DANGER_COLOURS[Danger.RED], 0.45, 0.0, 2.0)
			if _time >= overload_time:
				_overload()
		State.BLAST:
			_slow(500.0, delta)
			if _time > 0.4:
				_burn_out()
				_burnt = tired_time * 1.4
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
	if _lost_him():
		_home = global_position
		_go(State.PROWL)
		return
	_face_him()
	var away: Vector2 = _player.global_position - global_position
	_angle = lerp_angle(_angle, _angle_to_him(), 1.0 - exp(-6.0 * delta))
	if absf(away.x) < steam_range and absf(away.y) < 34.0 and _time > 0.2:
		_threaten(State.WINDUP, Danger.ORANGE)
		return
	var sees := _sees_him()
	# For an overload it rolls in close. If it can't get near him, it goes on to the next attack.
	var closing := _turn % 4 == 3
	if closing and _time > 4.0:
		_turn += 1
	if _time > reload_time and sees and is_on_floor() and (not closing or away.length() < overload_range * 0.75):
		_attack()
		return
	var way := 0
	if absf(away.x) < too_near and not closing:
		way = -facing
	elif absf(away.x) > (overload_range * 0.6 if closing else too_far) or not sees:
		way = facing
	if way != 0 and _can_go(way, 30.0):
		velocity.x = move_toward(velocity.x, way * roll_speed, 420.0 * delta)
	else:
		_slow(400.0, delta)


func _attack() -> void:
	_turn += 1
	_heavy = _turn % 4 == 2
	if _turn % 4 == 0:
		_threaten(State.OVERLOAD, Danger.RED)
		_zone = DangerZone.new()
		_zone.radius = overload_range
		_zone.colour = DANGER_COLOURS[Danger.RED]
		_zone.position = Vector2(0, -14)
		_zone.z_index = -1
		add_child(_zone)
	elif _heavy:
		_threaten(State.AIM, Danger.YELLOW)
	else:
		_go(State.AIM)


func _overload() -> void:
	var centre := global_position + Vector2(0, -14)
	if is_instance_valid(_zone):
		_zone.go_off()
	for i in 60:
		var way := Vector2.from_angle(randf() * TAU)
		_specks.add(centre + way * 10.0, way * randf_range(80, 230), spray_color if i % 3 else STEAM, 0.55, 0.0, 3.0)
	if is_instance_valid(_player):
		_player.get_node("Camera").shake(5.0)
		var body: Rect2 = _player.body_area()
		var nearest := centre.clamp(body.position, body.end)
		if nearest.distance_to(centre) < overload_range and not _player.power.walled_off(centre, body.get_center()):
			_player.take_hit(global_position, _danger_damage(), true, self)
	_carry_on(State.BLAST)


func _shoot() -> void:
	_fired += 1
	var way := Vector2(cos(_angle) * facing, sin(_angle))
	var coal := Coal.fire(_muzzle(), way * (heavy_speed if _heavy else coal_speed), _danger_damage(), self)
	if _heavy:
		coal.radius = 6.5
		# It has done its worst, so now a hit can stop it.
		danger = Danger.NONE
	add_sibling(coal)
	velocity.x = -facing * (110.0 if _heavy else 45.0)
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
		_threaten(State.WINDUP, Danger.ORANGE)
	else:
		_go(State.CHASE)


## It bursts, its wheel comes off, and what is left lies there buzzing. The wheel can be picked up and thrown.
func _on_death() -> void:
	for i in 26:
		_specks.add(global_position + Vector2(0, -18), Vector2.from_angle(randf() * TAU) * randf_range(30, 160), spray_color if i % 3 else STEAM, 0.6, 0.0, 2.0)
	if is_instance_valid(_player):
		_player.get_node("Camera").shake(3.0)
	get_tree().create_timer(0.75).timeout.connect(_leave_wreck)
	var wheel := CoreObject.new()
	wheel.kind = CoreObject.Kind.BALL
	wheel.size = 13.0
	wheel.weight = 2.0
	wheel.position = position + Vector2(0, -7)
	_add_wheel.call_deferred(wheel, -facing)


func _leave_wreck() -> void:
	if state != State.DEAD:
		return
	_wrecked = true
	var wreck := Wreck.new()
	wreck.position = position
	wreck.mirrored = facing < 0
	wreck.picture = _textures["death"]
	var row := clampi(roundi(rad_to_deg(_angle) / 15.0) + 4, 0, 8)
	wreck.region = Rect2(3 * frame_size.x, row * frame_size.y, frame_size.x, frame_size.y)
	add_sibling(wreck)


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
			var hot := _time > (heavy_aim if _heavy else aim_time) - lock_time - 0.14
			return ["aim", int(hot), row, 0.0, float(int(_time * 40.0) % 2) if hot else 0.0]
		State.FIRE:
			return ["fire", 0 if _time - (_fired - 1) * coal_gap < 0.08 else 1, row, 0.0, 0.0]
		State.WINDUP:
			return ["swell", 0 if _time < steam_windup * 0.5 else 1, row, 0.0, float(int(_time * 40.0) % 2)]
		State.OVERLOAD:
			# It shakes harder and harder.
			var built := _time / overload_time
			return ["swell", 0 if built < 0.45 else 1, row, 0.0, (float(int(_time * 40.0) % 2) - 0.5) * lerpf(1.0, 4.0, built)]
		State.STEAM, State.BLAST:
			return ["steam", 0 if _time < 0.16 else 1, row, 0.0, 0.0]
		State.TIRED:
			return ["cool", int(_time * 5.0) % 2, row, 0.0, 0.0]
		State.FROZEN:
			return ["hurt", 0, row, 0.0, 0.0]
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
