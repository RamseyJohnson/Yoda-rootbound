extends Node
## Everything he does with X.
## On the ground: tap for a three-hit combo, hold to charge, or flick a direction
## together with X for a strong attack. Flicked sideways, he dashes in and slashes.
## Holding forward with X is a lighter dash slash, and holding up a lighter upward swing.
## While crouching, a quick low poke.
## At core speed: quick swipes that alternate forehand and backhand without slowing him.
## In the air: eight directions. In front of him he uses the stick, behind him he kicks.

## Hold X this long for a full charge. It is released by itself a little later.
@export var charge_time := 0.9
## How close together the flick and the X press must be for a strong attack.
@export var flick_window := 0.1
## How long after a combo hit the next tap still continues the combo.
@export var combo_window := 0.3
## Share of normal gravity while he attacks in the air.
@export_range(0.0, 1.0) var air_float := 0.2
## Upward speed when a downward attack connects.
@export var pogo_speed := 290.0
## Shortest freeze when an attack connects. Stronger hits freeze for longer.
@export var hit_pause := 0.04

const AUTO_RELEASE := 0.6
## A tap held slightly too long does not count as charging.
const CHARGE_GRACE := 0.12
const LATE_FLICK := 0.06
const PRESS_BUFFER := 0.12
const COMBO: Array[StringName] = [&"jab1", &"jab2", &"jab3"]
## Air attacks by direction: x is ahead (1) or behind (-1), y is up (-1) or down (1).
const AIR := {
	Vector2i(1, 0): &"air_f", Vector2i(1, -1): &"air_uf", Vector2i(0, -1): &"air_u", Vector2i(-1, -1): &"air_ub",
	Vector2i(-1, 0): &"air_b", Vector2i(-1, 1): &"air_db", Vector2i(0, 1): &"air_d", Vector2i(1, 1): &"air_df",
}
## These use his feet, so what is in his weapon makes no difference.
const PLASMA_REACH := 1.3
const KICKS: Array[StringName] = [&"air_b", &"air_ub", &"air_db"]
## times: seconds per frame. windup: frames before the two that hit.
## area: what it covers facing right, measured from his feet. push: where it knocks things.
## power and full: damage, and damage at full charge (0 means it cannot be charged).
## charge_at: the frame he holds while charging, if not the last of the windup.
## dash: how fast he dashes in, from the frame after that until he strikes.
## cancel: first frame he can move, jump or attack out of. 99 means he is committed.
const ATTACKS := {
	&"jab1": {times = [0.04, 0.05, 0.03, 0.04, 0.06, 0.05, 0.05], windup = 2, cancel = 5, power = 1.0, full = 3.0, area = Rect2(4, -40, 40, 40), push = Vector2(1, 0), step = 0.0},
	&"jab2": {times = [0.035, 0.045, 0.03, 0.04, 0.06, 0.05, 0.05], windup = 2, cancel = 5, power = 1.0, full = 3.0, area = Rect2(2, -46, 42, 46), push = Vector2(1, -0.2), step = 0.0},
	&"jab3": {times = [0.07, 0.1, 0.035, 0.05, 0.1, 0.09, 0.07], windup = 2, cancel = 6, power = 2.0, full = 4.0, area = Rect2(4, -46, 46, 46), push = Vector2(1, -0.4), step = 60.0},
	&"side": {times = [0.06, 0.1, 0.05, 0.07, 0.035, 0.05, 0.11, 0.1, 0.09], windup = 4, charge_at = 1, dash = 480.0, cancel = 99, power = 3.0, full = 6.0, area = Rect2(2, -34, 52, 28), push = Vector2(1, -0.4), step = 110.0},
	&"lunge": {times = [0.035, 0.045, 0.04, 0.05, 0.03, 0.045, 0.07, 0.06, 0.05], windup = 4, dash = 420.0, cancel = 7, power = 1.5, full = 0.0, area = Rect2(2, -34, 48, 28), push = Vector2(1, -0.3), step = 90.0},
	&"up_light": {times = [0.035, 0.045, 0.03, 0.045, 0.07, 0.05], windup = 2, cancel = 4, power = 1.5, full = 0.0, area = Rect2(-20, -60, 46, 48), push = Vector2(0.15, -1), step = 0.0},
	&"up": {times = [0.06, 0.13, 0.035, 0.05, 0.11, 0.09, 0.08], windup = 2, cancel = 99, power = 3.0, full = 6.0, area = Rect2(-26, -66, 54, 52), push = Vector2(0, -1), step = 0.0},
	&"down": {times = [0.07, 0.12, 0.035, 0.045, 0.05, 0.07, 0.13], windup = 2, cancel = 99, power = 3.0, full = 6.0, area = Rect2(-36, -18, 72, 18), push = Vector2(1, -0.6), step = 0.0},
	&"run_fore": {times = [0.03, 0.035, 0.045, 0.07], windup = 1, cancel = 3, power = 1.0, full = 0.0, area = Rect2(2, -42, 44, 42), push = Vector2(1, -0.2), step = 0.0},
	&"run_back": {times = [0.03, 0.035, 0.045, 0.07], windup = 1, cancel = 3, power = 1.0, full = 0.0, area = Rect2(2, -42, 44, 42), push = Vector2(1, -0.2), step = 0.0},
	&"low": {times = [0.03, 0.03, 0.035, 0.04, 0.04], windup = 1, cancel = 4, power = 0.5, full = 0.0, area = Rect2(2, -18, 42, 18), push = Vector2(1, 0), step = 0.0},
	&"air_f": {times = [0.045, 0.03, 0.05, 0.06, 0.05, 0.05], windup = 1, cancel = 4, power = 1.0, full = 0.0, area = Rect2(0, -44, 42, 42), push = Vector2(1, 0)},
	&"air_uf": {times = [0.045, 0.03, 0.05, 0.06, 0.05, 0.05], windup = 1, cancel = 4, power = 1.0, full = 0.0, area = Rect2(-2, -60, 42, 48), push = Vector2(1, -1)},
	&"air_u": {times = [0.045, 0.03, 0.05, 0.06, 0.05, 0.05], windup = 1, cancel = 4, power = 1.0, full = 0.0, area = Rect2(-28, -60, 54, 36), push = Vector2(0, -1)},
	&"air_ub": {times = [0.045, 0.03, 0.05, 0.06, 0.05, 0.05], windup = 1, cancel = 4, power = 1.0, full = 0.0, area = Rect2(-32, -42, 32, 32), push = Vector2(-1, -1)},
	&"air_b": {times = [0.05, 0.03, 0.05, 0.05, 0.045, 0.05], windup = 1, cancel = 4, power = 1.0, full = 0.0, area = Rect2(-34, -30, 34, 26), push = Vector2(-1, 0)},
	&"air_db": {times = [0.045, 0.03, 0.05, 0.06, 0.05, 0.05], windup = 1, cancel = 4, power = 1.0, full = 0.0, area = Rect2(-32, -18, 34, 32), push = Vector2(-1, 1), pogo = true},
	&"air_d": {times = [0.045, 0.03, 0.05, 0.06, 0.05, 0.05], windup = 1, cancel = 4, power = 1.0, full = 0.0, area = Rect2(-24, -16, 50, 30), push = Vector2(0, 1), pogo = true},
	&"air_df": {times = [0.045, 0.03, 0.05, 0.06, 0.05, 0.05], windup = 1, cancel = 4, power = 1.0, full = 0.0, area = Rect2(-2, -24, 42, 36), push = Vector2(1, 1), pogo = true},
}

var active := false
var attack := &""
var frame := 0
## Seconds charged so far.
var charge := 0.0
var charging := false
var air_ready := true
## Power of the current swing once it is released.
var power := 0.0

var _timer := 0.0
var _age := 0.0
var _press := 0.0
var _combo := 0
var _backhand := false
var _combo_timer := 0.0
var _struck: Array[Node2D] = []
var _bounced := false
## The vine only lashes out once for each swing.
var _lashed := false
var _flick := Vector2i.ZERO
var _flick_timer := 0.0
var _flick_from := Vector2.ZERO
var _centred := true

@onready var player: CharacterBody2D = get_parent()


## Called by the player at the start of every physics frame.
func tick(direction: float, on_floor: bool, delta: float) -> void:
	_read_flick(delta)
	_press = PRESS_BUFFER if Input.is_action_just_pressed(&"attack") else maxf(_press - delta, 0.0)
	_combo_timer = maxf(_combo_timer - delta, 0.0)
	if active and is_air() == on_floor:
		# He landed during an air attack, or the ground went from under him.
		cancel()
	if active:
		_step(direction, delta)
	elif _press > 0.0 and player.can_attack():
		if player.travel.grab():
			_press = 0.0
		else:
			_start_for_input(on_floor)


func is_air() -> bool:
	return attack in AIR.values()


## True while a ground attack holds him in place.
func roots_him() -> bool:
	return active and not is_air() and not on_the_move()


## True for the swipes he makes without breaking his stride.
func on_the_move() -> bool:
	return attack == &"run_fore" or attack == &"run_back"


## True when he may dodge, jump or push out of what he is doing.
func can_cancel() -> bool:
	return not active or frame >= ATTACKS[attack].cancel


## True while he is rushing in before a dash slash.
func dashing() -> bool:
	return active and ATTACKS[attack].has("dash") and frame > ATTACKS[attack].get("charge_at", 1) and frame < ATTACKS[attack].windup


## A charged dash goes further.
func dash_speed() -> float:
	return ATTACKS[attack].dash * (1.0 + 0.5 * charge_share())


func gravity_share() -> float:
	return air_float if active and is_air() and not _bounced and player.velocity.y > -60.0 else 1.0


func charge_share() -> float:
	return clampf(inverse_lerp(CHARGE_GRACE, charge_time, charge), 0.0, 1.0)


## Forgets an X that was meant for something else.
func forget_press() -> void:
	_press = 0.0


func cancel() -> void:
	if dashing():
		# He ran off an edge. Don't let the dash throw him across the gap.
		player.velocity.x = clampf(player.velocity.x, -player.run_speed, player.run_speed)
	active = false
	charging = false


func _start_for_input(on_floor: bool) -> void:
	if not on_floor:
		if air_ready:
			air_ready = false
			if player.wall.on_wall():
				# From a wall he always swings out into the open.
				player.facing = -player.wall.side
				_start(&"air_f")
			else:
				_start(AIR[_air_direction()])
		return
	if player.cramped:
		_start(&"low")
	elif player.core_speed.active and absf(player.velocity.x) > player.run_speed * 0.8:
		_start(&"run_back" if _backhand else &"run_fore")
		_backhand = not _backhand
	elif _flick_timer > 0.0:
		_start_strong()
	elif player.crouching:
		_start(&"low")
	else:
		var stick: Vector2 = player._stick()
		if stick.y < -0.8:
			_start(&"up_light")
			return
		if _combo_timer <= 0.0:
			_combo = 0
			if absf(stick.x) > 0.8:
				# He opens with a dash, and the next taps carry on into the combo.
				player.facing = int(signf(stick.x))
				_start(&"lunge")
				return
		_start(COMBO[_combo])


func _start(which: StringName) -> void:
	active = true
	attack = which
	frame = 0
	charge = 0.0
	charging = false
	power = ATTACKS[which].power
	_timer = ATTACKS[which].times[0]
	_age = 0.0
	_press = 0.0
	_bounced = false
	_lashed = false
	_struck.clear()
	player.attack_started(is_air())


func _start_strong() -> void:
	_flick_timer = 0.0
	if _flick.x != 0:
		player.facing = _flick.x
		_start(&"side")
	else:
		_start(&"up" if _flick.y < 0 else &"down")


## The held direction in eight steps, relative to the way he faces. Nothing held means ahead.
func _air_direction() -> Vector2i:
	var stick: Vector2 = player._stick()
	if stick == Vector2.ZERO:
		return Vector2i(1, 0)
	var snapped_stick := Vector2.from_angle(snappedf(stick.angle(), PI / 4.0))
	return Vector2i(roundi(snapped_stick.x) * player.facing, roundi(snapped_stick.y))


## A flick is the stick going from near the centre, or from another direction, to the edge.
func _read_flick(delta: float) -> void:
	_flick_timer = maxf(_flick_timer - delta, 0.0)
	var stick := Vector2(
		Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"aim_up", &"aim_down")
	)
	if stick.length() < 0.4:
		_centred = true
	elif stick.length() >= 0.7 and (_centred or absf(stick.angle_to(_flick_from)) > PI / 3.0):
		_centred = false
		_flick_from = stick
		_flick_timer = flick_window
		if absf(stick.x) >= absf(stick.y):
			_flick = Vector2i(int(signf(stick.x)), 0)
		else:
			_flick = Vector2i(0, int(signf(stick.y)))


func _step(direction: float, delta: float) -> void:
	var data: Dictionary = ATTACKS[attack]
	_age += delta
	if _age <= LATE_FLICK and _flick_timer > 0.0 and attack in COMBO and not player.cramped:
		# The flick came just after X.
		_start_strong()
		return
	_timer -= delta
	if frame == data.get("charge_at", data.windup - 1) and _timer <= 0.0 and data.full > 0.0:
		charging = Input.is_action_pressed(&"attack") and charge < charge_time + AUTO_RELEASE
		if charging:
			charge += delta
			_timer = 0.0
			return
	if dashing() and _in_reach(data):
		# No need to run past it.
		frame = data.windup - 1
		_timer = 0.0
	while _timer <= 0.0:
		frame += 1
		if frame >= data.times.size():
			_finish()
			return
		_timer += data.times[frame]
		if frame == data.windup:
			if data.full > 0.0:
				power = lerpf(data.power, data.full, charge_share())
			if roots_him():
				player.velocity.x = player.facing * data.step * (1.0 + charge_share())
	if frame == data.windup or frame == data.windup + 1:
		_hit(data)
	elif frame >= data.cancel:
		if _press > 0.0 and (not is_air() or air_ready):
			_finish()
			_start_for_input(not is_air())
		elif roots_him() and (direction != 0.0 or player.wants_to_jump()):
			_finish()


func _finish() -> void:
	active = false
	if attack in COMBO:
		_combo = (COMBO.find(attack) + 1) % COMBO.size()
		_combo_timer = combo_window
	elif attack == &"lunge":
		_combo = 0
		_combo_timer = combo_window


## What the swing covers, measured from his feet. Plasma makes it longer.
func _area(data: Dictionary) -> Rect2:
	var area: Rect2 = data.area
	if charge_share() > 0.0:
		area = area.grow(6.0 * charge_share())
	if player.power_ups.on(Elements.PLASMA) and attack not in KICKS:
		area = Rect2(area.position * PLASMA_REACH, area.size * PLASMA_REACH)
	if player.facing < 0:
		area.position.x = -area.end.x
	return area


## Whether a swing with plasma in it is passing through this point.
func cuts(point: Vector2) -> bool:
	if not active or not player.power_ups.on(Elements.PLASMA) or attack in KICKS:
		return false
	var data: Dictionary = ATTACKS[attack]
	return frame >= data.windup - 1 and frame <= data.windup + 2 and _area(data).grow(5.0).has_point(point - player.global_position)


## Everything the swing covers that can be struck.
func _targets(data: Dictionary) -> Array[Node2D]:
	var area := _area(data)
	var box := RectangleShape2D.new()
	box.size = area.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = box
	query.transform = Transform2D(0.0, player.global_position + area.get_center())
	query.exclude = [player.get_rid()]
	var targets: Array[Node2D] = []
	for found in player.get_world_2d().direct_space_state.intersect_shape(query):
		var body: Node2D = found.collider
		if body.has_method(&"struck"):
			targets.append(body)
	return targets


## Whether something ahead is close enough to strike well.
func _in_reach(data: Dictionary) -> bool:
	for body in _targets(data):
		var ahead: float = (body.global_position.x - player.global_position.x) * player.facing
		if ahead > 0.0 and ahead < 30.0:
			return true
	return false


## Strikes anything with a struck(direction, power) method, once per attack.
func _hit(data: Dictionary) -> void:
	var targets := _targets(data)
	if player.power_ups.on(Elements.GROWTH) and attack not in KICKS:
		if not _lashed:
			_lashed = true
			var way: Vector2 = data.push
			for body in player.power_ups.lash(Vector2(way.x * player.facing, way.y if is_air() or absf(way.y) > 0.9 else 0.0).normalized()):
				if body not in targets:
					targets.append(body)
	for body in targets:
		if body in _struck:
			continue
		if _struck.is_empty():
			_timer += hit_pause + 0.01 * power
		_struck.append(body)
		var push: Vector2 = data.push
		push.x *= player.facing
		if attack == &"down":
			# The sweep covers both sides, so it knocks things away from him.
			push.x = absf(push.x) * signf(body.global_position.x - player.global_position.x)
		var kind: StringName = player.stored.in_weapon()
		if body is Enemy:
			power *= player.power_ups.ambush()
		if kind != &"" and kind != Elements.GROWTH and attack not in KICKS:
			Elements.strike(body, push.normalized(), power, kind, false)
			for i in 12:
				player.specks.add(body.global_position + Vector2(0, -8), (push.normalized() + Vector2.from_angle(randf() * TAU) * 0.8) * randf_range(30, 130), Elements.BRIGHT[kind] if i % 3 == 0 else Elements.COLOURS[kind], 0.4, 0.0, 2.0)
		else:
			body.struck(push.normalized(), power)
		if is_air():
			air_ready = true
			if data.get("pogo", false) and not _bounced:
				_bounced = true
				player.pogo(pogo_speed)
