extends Node
## What B does on the ground.
## - Tap: a quick push ahead, or up or diagonally up if the stick is held that way.
## - Crouch, then hold: a shield that soaks up hits from in front.
## - Hold: he charges. When he lets go, or after charge_time, it happens:
##   - Tilting up lifts whatever is in range, or catches it in mid-air.
##   - The stick then throws it in any of 16 directions. Away from his front pulls. Centred drops it.
##   - With nothing lifted, a direction still pushes or pulls what is in range, but more weakly.
##   - With nothing lifted and the stick centred or down, he slams the ground.

@export_group("Reach")
## How far ahead he can take hold of things. Upgrades can raise this.
@export var reach := 130.0
## How far from straight ahead, in degrees.
@export var reach_angle := 80.0
@export var tap_reach := 100.0
@export var slam_reach := 95.0
## The core works through this much solid wall or floor, in pixels.
@export var thin_wall := 24.0

@export_group("Strength")
## The longest he can charge.
@export var charge_time := 2.0
## Letting go sooner than this is a tap.
@export var tap_time := 0.16
## Share of full strength with no charge.
@export_range(0.0, 1.0) var least_strength := 0.45
@export var throw_speed := 620.0
## Share of throw_speed for things he has not lifted first.
@export_range(0.0, 1.0) var unlifted_share := 0.55
@export var tap_speed := 300.0
@export var slam_speed := 420.0

@export_group("Energy")
@export var tap_cost := 12.0
@export var air_push_cost := 8.0
## Per second of charging.
@export var charge_cost := 14.0
## Extra per second while he holds things up.
@export var hold_cost := 6.0
@export var slam_cost := 8.0
## Per second of holding the shield up.
@export var shield_cost := 5.0
## For each hit it soaks up.
@export var absorb_cost := 15.0

enum Mode { NONE, CHARGE, SHIELD, ACT }
enum Act { TAP, THROW, PULL, SLAM, DROP }

const CENTRE := Vector2(0, -14)
const STEP := PI / 8.0
## The stick still counts for this long after it springs back.
const AIM_MEMORY := 0.12
## Things that come into range this soon after he tilts up are still caught.
const CATCH_WINDOW := 0.1
const LENGTHS := {Act.TAP: 0.24, Act.THROW: 0.38, Act.PULL: 0.38, Act.SLAM: 0.5, Act.DROP: 0.16}
## When in each move the core goes off.
const MOMENTS := {Act.TAP: 0.03, Act.THROW: 0.07, Act.PULL: 0.1, Act.SLAM: 0.13, Act.DROP: 0.0}

var mode := Mode.NONE
var act := Act.TAP
## Seconds charged so far.
var charge := 0.0
var lifted: Array[Node2D] = []
var absorbed := 0
var impact := 0.0
var direction := Vector2.ZERO
var _strength := 0.0
var _act_age := 0.0
var _fired := false
var _was_lifted := false
var _tilt := Vector2.ZERO
var _tilt_age := 1.0
var _centred := false
## True while the stick has not moved on since the tilt that lifted things.
var _same_tilt := false
var _catching := 0.0
var _outlined: Array[Node2D] = []
var _air: CoreWarble
var _held_air := {}
var _speck_timer := 0.0

@onready var player: CharacterBody2D = get_parent()
@onready var energy: Node = $"../CoreEnergy"


func busy() -> bool:
	return mode != Mode.NONE


func strength_share() -> float:
	return clampf(charge / charge_time, 0.0, 1.0)


## Called when B is pressed on the ground. Returns false if he has not got the energy.
func start(crouching: bool) -> bool:
	if not energy.spend(shield_cost if crouching else charge_cost * tap_time):
		return false
	player.put_weapon_away()
	player.melee.cancel()
	charge = 0.0
	lifted.clear()
	_was_lifted = false
	_tilt = player._stick()
	_tilt_age = 0.0 if _tilt != Vector2.ZERO else 1.0
	_centred = _tilt == Vector2.ZERO
	_same_tilt = false
	_catching = 0.0
	impact = 0.0
	mode = Mode.SHIELD if crouching else Mode.CHARGE
	_air = CoreWarble.shimmer(24.0 if crouching else 52.0)
	player.add_sibling(_air)
	return true


## Stops everything and lets go of whatever he is holding.
func cancel() -> void:
	for thing in _valid(lifted):
		thing.core_drop()
	_end()


func _end() -> void:
	mode = Mode.NONE
	lifted.clear()
	_outline([], [])
	_clear_air()


func tick(on_floor: bool, delta: float) -> void:
	if mode == Mode.NONE:
		return
	impact = maxf(impact - delta, 0.0)
	if not on_floor and mode != Mode.ACT:
		cancel()
		return
	match mode:
		Mode.CHARGE:
			_charge_step(delta)
		Mode.SHIELD:
			if not Input.is_action_pressed(&"core") or not energy.drain(shield_cost * delta):
				_end()
			elif _air:
				_air.global_position = player.global_position + Vector2(player.facing * 15.0, -16.0)
				_air.wobble = 1.1 + impact * 14.0
		Mode.ACT:
			_act_age += delta
			if not _fired and _act_age >= MOMENTS[act]:
				_fired = true
				_fire()
			if _act_age >= LENGTHS[act]:
				_end()


# --- Charging

func _charge_step(delta: float) -> void:
	var holding := Input.is_action_pressed(&"core")
	_read_stick(delta)
	if not holding and charge < tap_time:
		_tap()
		return
	charge += delta
	lifted = _valid(lifted)
	var has_energy: bool = energy.drain((charge_cost + (hold_cost if lifted.size() > 0 else 0.0)) * delta)
	if _catching > 0.0:
		_catching -= delta
		_take_hold()
	if not holding or charge >= charge_time or not has_energy:
		_release()
		return
	_show_targets()
	_shimmer(delta)


func _read_stick(delta: float) -> void:
	var stick: Vector2 = player._stick()
	_tilt_age += delta
	if stick == Vector2.ZERO:
		_centred = true
		_same_tilt = false
		return
	if _centred and lifted.is_empty() and stick.y < -0.7:
		_catching = CATCH_WINDOW
		_same_tilt = true
	if _same_tilt and stick.y > -0.7:
		_same_tilt = false
	_centred = false
	# The tilt that lifts things only throws them if he is still holding it at the end.
	_tilt = stick
	_tilt_age = AIM_MEMORY if _same_tilt else 0.0


## Where the stick points, in 16 steps. Zero when it is centred.
func _aim() -> Vector2:
	if player._stick() == Vector2.ZERO and _tilt_age >= AIM_MEMORY:
		return Vector2.ZERO
	return Vector2.from_angle(snappedf(_tilt.angle(), STEP))


func _take_hold() -> void:
	for body in _in_front(reach):
		if body.has_method(&"core_hold") and body not in lifted:
			body.core_hold(player)
			lifted.append(body)
			var air := CoreWarble.shimmer(20.0)
			air.wobble = 1.3
			player.add_sibling(air)
			_held_air[body] = air


func _tap() -> void:
	if not energy.spend(tap_cost):
		_end()
		return
	direction = Vector2(player.facing, 0)
	if _tilt_age < tap_time + AIM_MEMORY and _tilt.y < -0.3:
		direction = Vector2.from_angle(snappedf(_tilt.angle(), STEP))
		if absf(direction.x) > 0.1:
			player.facing = int(signf(direction.x))
	_strength = 1.0
	_begin(Act.TAP)


func _release() -> void:
	direction = _aim()
	_strength = lerpf(least_strength, 1.0, strength_share())
	_was_lifted = not lifted.is_empty()
	if _was_lifted and direction == Vector2.ZERO:
		for thing in lifted:
			thing.core_drop()
		lifted.clear()
		_begin(Act.DROP)
	elif not _was_lifted and (direction == Vector2.ZERO or direction.y > 0.99):
		energy.drain(slam_cost)
		_begin(Act.SLAM)
	elif direction.x * player.facing < -0.01:
		_begin(Act.PULL)
	else:
		_begin(Act.THROW)


func _begin(which: Act) -> void:
	mode = Mode.ACT
	act = which
	_act_age = 0.0
	_fired = false
	_outline([], [])
	_clear_air()


# --- The moment it goes off

func _fire() -> void:
	var centre := player.global_position + CENTRE
	match act:
		Act.TAP:
			for body in _in_cone(direction, tap_reach, 42.0):
				_shove(body, direction * tap_speed, 1.0)
			_wave(direction, tap_reach * 0.8, 4.0)
		Act.THROW, Act.PULL:
			var speed := throw_speed * _strength
			if _was_lifted:
				for body in _valid(lifted):
					body.core_thrown(direction * speed, player)
				lifted.clear()
			else:
				for body in _in_front(reach):
					_shove(body, direction * speed * unlifted_share, 1.0 + 2.0 * _strength)
			_wave(direction, 110.0, lerpf(4.0, 8.0, _strength))
		Act.SLAM:
			var wide := _slam_reach()
			for body in _around(wide):
				var away: Vector2 = body.global_position - player.global_position
				var near := 1.0 - 0.5 * clampf(away.length() / wide, 0.0, 1.0)
				# Things on his level are thrown up as well as out. Things under a thin floor skitter outwards.
				var push := (away.normalized() + Vector2(0.0, -0.8)).normalized()
				if away.y > 8.0:
					push = Vector2(0.95 if away.x >= 0.0 else -0.95, -0.3)
				_shove(body, push * slam_speed * _strength * near, 1.0 + 4.0 * _strength * near)
			_wave(Vector2.ZERO, wide * 1.15, lerpf(5.0, 10.0, _strength))
			var burst := CoreBurst.new()
			burst.against_surface = true
			burst.position = player.position
			player.add_sibling(burst)
			player.get_node("Camera").shake(2.0 + 3.0 * _strength)
			for i in 18:
				player.specks.add(player.global_position + Vector2(randf_range(-26, 26), -2), Vector2(randf_range(-90, 90), randf_range(-120, -20)), player.DUST_COLOR, 0.5, 0.0, 2.0)


func _slam_reach() -> float:
	return slam_reach * lerpf(0.7, 1.0, strength_share())


func _shove(body: Node2D, velocity: Vector2, power: float) -> void:
	if body.has_method(&"core_hurt"):
		body.core_hurt(roundf(power), velocity.normalized())
	if body.has_method(&"core_thrown"):
		# Something lying on the floor needs a small hop, or it only grinds along.
		if velocity.y > -60.0 and body.global_position.y < player.global_position.y:
			velocity.y = minf(velocity.y, -absf(velocity.x) * 0.25)
		body.core_thrown(velocity, player)
	else:
		body.core_pushed(velocity.normalized(), velocity.length())


## The warped air that goes with it, from his hands outwards.
func _wave(way: Vector2, radius: float, strength: float) -> void:
	var wave := CoreWarble.burst(radius, strength, way)
	var pulling := act == Act.PULL
	wave.global_position = player.global_position + CENTRE + (Vector2(player.facing * 70.0, 0.0) if pulling else way * 6.0)
	if way == Vector2.ZERO:
		wave.global_position = player.global_position + Vector2(0, -4)
	player.add_sibling(wave)
	if way != Vector2.ZERO and not pulling:
		var burst := CoreBurst.new()
		burst.direction = -way
		burst.position = player.position + CENTRE + way * 8.0
		player.add_sibling(burst)


# --- Finding things

func _valid(things: Array[Node2D]) -> Array[Node2D]:
	return things.filter(func(thing: Variant) -> bool: return is_instance_valid(thing) and not thing.is_queued_for_deletion())


## Everything the core can affect within a distance, unless too much wall is in the way.
func _around(distance: float) -> Array[Node2D]:
	var centre := player.global_position + CENTRE
	var circle := CircleShape2D.new()
	circle.radius = distance
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, centre)
	query.collision_mask = 2 | 4
	var found: Array[Node2D] = []
	for hit in player.get_world_2d().direct_space_state.intersect_shape(query, 64):
		var body: Node2D = hit.collider
		if body.has_method(&"core_outline") and body not in found and _wall_between(centre, body.global_position) <= thin_wall:
			found.append(body)
	return found


func _in_cone(way: Vector2, distance: float, half_angle: float) -> Array[Node2D]:
	var centre := player.global_position + CENTRE
	return _around(distance).filter(func(body: Node2D) -> bool:
		var away := body.global_position - centre
		return away.length() < 16.0 or absf(way.angle_to(away)) <= deg_to_rad(half_angle))


func _in_front(distance: float) -> Array[Node2D]:
	return _in_cone(Vector2(player.facing, 0), distance, reach_angle)


## How much solid wall or floor lies between two points, in pixels.
func _wall_between(from: Vector2, to: Vector2) -> float:
	var space := player.get_world_2d().direct_space_state
	var point := PhysicsPointQueryParameters2D.new()
	point.collision_mask = 1
	point.exclude = [player.get_rid()]
	var steps := int(from.distance_to(to) / 4.0)
	var solid := 0.0
	for i in steps:
		point.position = from.lerp(to, float(i) / steps)
		if not space.intersect_point(point, 1).is_empty():
			solid += 4.0
	return solid


# --- Showing it

func _show_targets() -> void:
	if not lifted.is_empty():
		_outline(lifted, [])
		return
	var aim := _aim()
	var slam: Array[Node2D] = []
	if aim == Vector2.ZERO or aim.y > 0.99:
		slam = _around(_slam_reach())
	_outline(_in_front(reach), slam)


## Bright outlines for what he has aimed at, and fainter ones for what only a slam would reach.
func _outline(bright: Array[Node2D], faint: Array[Node2D]) -> void:
	for body in _valid(_outlined):
		if body not in bright and body not in faint:
			body.core_outline(0.0)
	_outlined = bright.duplicate()
	for body in faint:
		if body not in bright:
			body.core_outline(0.45)
			_outlined.append(body)
	for body in bright:
		body.core_outline(1.0)


func _shimmer(delta: float) -> void:
	if _air:
		_air.global_position = player.global_position + Vector2(0, -12)
		_air.wobble = lerpf(0.5, 2.4, strength_share())
	for body in _held_air.keys():
		if is_instance_valid(body):
			_held_air[body].global_position = body.global_position
		else:
			_held_air[body].queue_free()
			_held_air.erase(body)
	# Grit lifts off the floor around him.
	_speck_timer -= delta
	if _speck_timer <= 0.0:
		_speck_timer = lerpf(0.07, 0.025, strength_share())
		player.specks.add(player.global_position + Vector2(randf_range(-32, 32), -1), Vector2(0, randf_range(-60, -25)), player.TRAIL_COLOR, 0.7, 0.0, 2.0 if randf() < 0.4 else 1.0)


func _clear_air() -> void:
	if _air:
		_air.queue_free()
		_air = null
	for air: CoreWarble in _held_air.values():
		air.queue_free()
	_held_air.clear()


# --- The shield

## Call this before anything hurts him. Returns true if the shield soaked it up.
func absorb(from: Vector2, damage := 1.0) -> bool:
	if mode != Mode.SHIELD or (from.x - player.global_position.x) * player.facing < -4.0:
		return false
	energy.drain(absorb_cost * damage)
	absorbed += 1
	impact = 0.2
	var hand := player.global_position + Vector2(player.facing * 15.0, -16.0)
	var wave := CoreWarble.burst(34.0, 4.0)
	wave.global_position = hand
	player.add_sibling(wave)
	for i in 8:
		player.specks.add(hand, Vector2.from_angle(randf() * TAU) * randf_range(20, 90), player.TRAIL_COLOR, 0.4)
	return true


# --- His pose

## The animation (without its side) and frame to draw.
func pose() -> Array:
	match mode:
		Mode.SHIELD:
			return ["coreshield", 2 if impact > 0.05 else int(charge_beat(160)) % 2]
		Mode.CHARGE:
			if not lifted.is_empty():
				return ["corelift", int(charge_beat(320)) % 2]
			return ["corecharge", 0 if charge < 0.1 else 1 + int(charge_beat(220 if strength_share() < 0.6 else 110)) % 2]
	var ahead := Vector2(direction.x * player.facing, direction.y)
	match act:
		Act.TAP:
			return ["coretap", 5 if _act_age < 0.03 else clampi(roundi(Vector2.UP.angle_to(ahead) / STEP), 0, 4)]
		Act.THROW:
			return ["corethrow", 9 if _act_age < 0.07 else clampi(roundi(absf(Vector2.UP.angle_to(ahead)) / STEP), 0, 8)]
		Act.PULL:
			return ["corepull", 0 if _act_age < 0.1 else (2 if ahead.y < -0.5 else 3 if ahead.y > 0.5 else 1)]
		Act.SLAM:
			return ["coreslam", 0 if _act_age < 0.11 else 1 if _act_age < 0.34 else 2]
	return ["corecharge", 0]


func charge_beat(period: int) -> float:
	return Time.get_ticks_msec() / float(period)
