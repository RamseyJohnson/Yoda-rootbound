extends Node
## What B does on the ground, and the absorb on the left trigger.
## - Tap B: a quick push ahead, or up or diagonally up if the stick is held that way.
## - Hold B: he charges. When he lets go, or after charge_time, it happens:
##   - Tilting up lifts whatever is in range, or catches it in mid-air.
##   - The stick then throws it in any of 16 directions. Away from his front pulls. Centred drops it.
##   - With nothing lifted, a direction still pushes or pulls what is in range, but more weakly.
##   - With nothing lifted and the stick centred, he bursts it outwards all round him.
## - Down and B: the down smash. Fully charged, it breaks floors that can be broken.
## - Hold the left trigger: the absorb, in any of 16 directions, on the ground or in the air. Shots and electricity in a cone
##   that way are drawn in to his hand. They feed his gimer, and he can hold on to some of it (StoredEnergy).
##   It does nothing against teeth and claws.
## - B while absorbing: he sends out what he has stored. Each kind does something different (Elements).
## - X while absorbing: he turns it into a power-up (PowerUps).

@export_group("Reach")
## How far ahead he can take hold of things. Upgrades can raise this.
@export var reach := 130.0
## How far from straight ahead, in degrees.
@export var reach_angle := 80.0
@export var tap_reach := 100.0
@export var slam_reach := 95.0
## How far the absorb reaches from his middle, and how wide its cone is, in degrees.
@export var absorb_reach := 70.0
@export var absorb_angle := 60.0
@export var smash_reach := 80.0
## The core works through this much solid wall or floor, in pixels.
@export var thin_wall := 24.0

@export_group("Knocking shots back")
## How close a shot must be when a push goes off.
@export var return_reach := 36.0
## How long each push can still catch one.
@export var return_window := 0.1
@export_group("Strength")
## Power upgrades raise this. Each enemy has a level it takes to lift it (core_needs).
@export var core_level := 1
## How long he can hold an enemy that only just matches his level, and how much longer for each level above it.
@export var hold_time := 1.6
@export var hold_time_per_level := 0.8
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

@export_group("Down smash")
## Whether he has learned it yet.
@export var can_smash := true
## How long it takes to charge fully.
@export var smash_time := 1.1
@export var smash_speed := 360.0
## Energy it takes, with no charge and with a full one, on top of charging.
@export var smash_least_cost := 12.0
@export var smash_cost := 30.0
@export_group("Shooting back")
@export var shoot_gap := 0.2
## Units a second for flame, electricity and water.
@export var stream_rate := 1.0
## It bends towards an enemy within this many degrees of where he aims.
@export var shoot_help := 14.0
## The same for things he throws in an arc.
@export var throw_help := 24.0

@export_group("Energy")
@export var tap_cost := 12.0
@export var air_push_cost := 8.0
## Per second of charging.
@export var charge_cost := 14.0
## Extra per second while he holds things up.
@export var hold_cost := 6.0
@export var slam_cost := 8.0
## Per second of holding the absorb.
@export var absorb_hold_cost := 5.0
## For each shot it draws in.
@export var absorb_cost := 6.0

enum Mode { NONE, CHARGE, ABSORB, ACT, SMASH }
enum Act { TAP, THROW, PULL, BURST, DROP, SMASH, IMBUE }

const CENTRE := Vector2(0, -14)
## A tap still gives this much of a stream.
const STREAM_LEAST := 0.14
## How hard each pushes him back in the air.
const STREAM_KICK := {Elements.FIRE: 220.0, Elements.ELECTRIC: 60.0, Elements.WATER: 700.0}
const DRINK_GAP := 0.5
const STEP := PI / 8.0
## The stick still counts for this long after it springs back.
const AIM_MEMORY := 0.12
## Things that come into range this soon after he tilts up are still caught.
const CATCH_WINDOW := 0.1
const LENGTHS := {Act.TAP: 0.24, Act.THROW: 0.38, Act.PULL: 0.38, Act.BURST: 0.44, Act.DROP: 0.16, Act.SMASH: 0.46, Act.IMBUE: 0.34}
## When in each move the core goes off.
const MOMENTS := {Act.TAP: 0.03, Act.THROW: 0.07, Act.PULL: 0.1, Act.BURST: 0.1, Act.DROP: 0.0, Act.SMASH: 0.1, Act.IMBUE: 0.1}

var mode := Mode.NONE
var act := Act.TAP
## Seconds charged so far.
var charge := 0.0
var lifted: Array[Node2D] = []
## How long he has held each enemy.
var _held_for := {}
## True if something got away from him during this charge.
var _lost_grip := false
var absorbed := 0
## Shots knocked back.
var returned := 0
var _returning := 0.0
var _return_way := Vector2.ZERO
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
var _speck_timer := 0.0
## Shots on their way to his hand, and how much energy is in them.
var _incoming := 0
var _incoming_units := 0.0
## Which way he is absorbing.
var way := Vector2.RIGHT
## Counts down after he shoots.
var _shot_wait := 0.0
var _streaming := &""
var _stream_least := 0.0
var _stream: EnergyStream
var _drink := 0.0
## What he is absorbing from.
var _source: Node
## He ran out of energy, so he has to let go of the trigger first.
var _worn_out := false
## Where his palm is in each pose, from the drawings.
var _palms: Dictionary = preload("res://assets/hero/core/palms.json").data
var _air: CoreWarble

@onready var player: CharacterBody2D = get_parent()
@onready var energy: Node = $"../CoreEnergy"
@onready var stored: StoredEnergy = $"../StoredEnergy"


func _ready() -> void:
	_air = CoreWarble.around(player, 76.0, self)
	_air.keep_still(0.0)
	_air.strength = 0.5
	_stream = EnergyStream.new()
	_stream.player = player
	add_child(_stream)


func absorbing() -> bool:
	return mode == Mode.ABSORB


## His open hand while he absorbs.
func hand() -> Vector2:
	var palm: Array = _palms["%s_%s" % [_absorb_sheet(), "far" if player.facing < 0 else "near"]][_steps_from_up(way)]
	return player.global_position + Vector2(palm[0] * player.facing, palm[1])


func _absorb_sheet() -> String:
	return "coreabsorb" if player.is_on_floor() else "coreabsorbair"


## How many steps of 22.5 degrees a direction is from straight up.
func _steps_from_up(aim: Vector2) -> int:
	return clampi(roundi(absf(Vector2.UP.angle_to(aim)) / STEP), 0, 8)


func busy() -> bool:
	return mode != Mode.NONE


func strength_share() -> float:
	return clampf(charge / (smash_time if mode == Mode.SMASH else charge_time), 0.0, 1.0)


## Called when B is pressed on the ground. Returns false if he has not got the energy.
func start(down: bool) -> bool:
	if not energy.spend(charge_cost * tap_time):
		return false
	player.melee.cancel()
	charge = 0.0
	lifted.clear()
	_held_for.clear()
	_lost_grip = false
	_was_lifted = false
	_tilt = player._stick()
	_tilt_age = 0.0 if _tilt != Vector2.ZERO else 1.0
	_centred = _tilt == Vector2.ZERO
	_same_tilt = false
	_catching = 0.0
	impact = 0.0
	mode = Mode.SMASH if down and can_smash else Mode.CHARGE
	return true


## Called while the left trigger is held and he is free. Returns false if he can't yet.
func start_absorb() -> bool:
	if _worn_out or not energy.spend(absorb_hold_cost * 0.1):
		return false
	player.melee.cancel()
	mode = Mode.ABSORB
	impact = 0.0
	_incoming = 0
	_incoming_units = 0.0
	way = Vector2(player.facing, 0)
	_aim_absorb()
	return true


## Stops everything and lets go of whatever he is holding.
func cancel() -> void:
	for thing in _valid(lifted):
		thing.core_drop()
	_end()


func _end() -> void:
	mode = Mode.NONE
	_streaming = &""
	lifted.clear()
	_outline([], [])


func tick(on_floor: bool, delta: float) -> void:
	# It starts at his palm and only spreads outwards, so none of it is on him.
	_air.at = hand() - player.global_position
	_air.only_way(way, deg_to_rad(absorb_angle * 0.5))
	_air.pull = 1.6 + impact * 7.0
	_air.show_for(mode == Mode.ABSORB and not stored.full() and _streaming == &"", delta)
	_shot_wait = maxf(_shot_wait - delta, 0.0)
	if not Input.is_action_pressed(&"absorb"):
		_worn_out = false
	_returning = maxf(_returning - delta, 0.0)
	if mode == Mode.NONE:
		return
	impact = maxf(impact - delta, 0.0)
	if not on_floor and (mode == Mode.CHARGE or mode == Mode.SMASH):
		cancel()
		return
	match mode:
		Mode.CHARGE:
			_charge_step(delta)
		Mode.ABSORB:
			if not Input.is_action_pressed(&"absorb"):
				_end()
			elif not energy.drain(absorb_hold_cost * delta) and _incoming == 0:
				_worn_out = true
				_end()
			else:
				_aim_absorb()
				if Input.is_action_just_pressed(&"core"):
					_shoot()
				elif Input.is_action_just_pressed(&"attack") and stored.amount > 0.0:
					_begin(Act.IMBUE)
				if mode == Mode.ABSORB and _streaming != &"":
					_keep_streaming(delta)
				elif not stored.full():
					_suck(delta)
				if mode == Mode.ABSORB and _streaming == &"":
					_drink_from_sources(delta)
		Mode.SMASH:
			_smash_step(delta)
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
	if can_smash and charge < 0.1 and lifted.is_empty() and player._stick().y > 0.85:
		# He pressed B just before down.
		mode = Mode.SMASH
		return
	if not holding and charge < tap_time:
		_tap()
		return
	charge += delta
	lifted = _valid(lifted)
	var has_energy: bool = energy.drain((charge_cost + (hold_cost if lifted.size() > 0 else 0.0)) * delta)
	if _catching > 0.0:
		_catching -= delta
		_take_hold()
	_tire_of_holding(delta)
	if not holding or charge >= charge_time or not has_energy:
		_release()
		return
	_show_targets()
	_raise_grit(delta)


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
		if not body.has_method(&"core_hold") or body in lifted or _held_for.has(body):
			continue
		if body is Enemy:
			_held_for[body] = 0.0
			if body.too_strong() or body.unstoppable():
				body.core_resist()
				continue
		body.core_hold(player)
		lifted.append(body)


## Enemies struggle free in the end. Boxes and balls don't.
func _tire_of_holding(delta: float) -> void:
	for body in lifted.duplicate():
		if body is Enemy:
			_held_for[body] += delta
			if _held_for[body] > hold_time + hold_time_per_level * (core_level - body.core_needs):
				lifted.erase(body)
				body.core_outline(0.0)
				body.core_break_free()
				_lost_grip = true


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
	elif not _was_lifted and _lost_grip:
		_begin(Act.DROP)
	elif not _was_lifted and (direction == Vector2.ZERO or direction.y > 0.99):
		energy.drain(slam_cost)
		_begin(Act.BURST)
	elif direction.x * player.facing < -0.01:
		_begin(Act.PULL)
	else:
		_begin(Act.THROW)


## He charges the down smash for as long as B is held, and it stays full until it goes off.
func _smash_step(delta: float) -> void:
	var was_full := strength_share() >= 1.0
	charge += delta
	var has_energy: bool = was_full or energy.drain(charge_cost * delta)
	if strength_share() >= 1.0 and not was_full:
		for i in 20:
			var out := Vector2.from_angle(randf() * TAU)
			player.specks.add(player.global_position + Vector2(0, -30) + out * 4.0, out * randf_range(40, 110), Color(1, 1, 1, 0.95), 0.35, 0.0, 2.0)
	_raise_grit(delta)
	if Input.is_action_pressed(&"core") and charge < charge_time and has_energy:
		return
	# Without the energy to pay for it, it is weaker.
	_strength = minf(strength_share(), clampf(energy.energy / smash_cost, 0.0, 1.0))
	energy.drain(lerpf(smash_least_cost, smash_cost, _strength))
	_begin(Act.SMASH)


func _begin(which: Act) -> void:
	mode = Mode.ACT
	act = which
	_act_age = 0.0
	_fired = false
	_outline([], [])


# --- The moment it goes off

func _fire() -> void:
	var centre := player.global_position + CENTRE
	match act:
		Act.TAP:
			for body in _in_cone(direction, tap_reach, 42.0):
				_shove(body, direction * tap_speed, 1.0)
			_stir(direction, 42.0, tap_reach, direction, tap_speed)
			_wave(direction)
			open_return(direction)
		Act.THROW, Act.PULL:
			var speed := throw_speed * _strength
			if _was_lifted:
				for body in _valid(lifted):
					body.core_thrown(direction * speed, player)
				lifted.clear()
			else:
				for body in _in_front(reach):
					_shove(body, direction * speed * unlifted_share, 1.0 + 2.0 * _strength)
			_stir(Vector2(player.facing, 0), reach_angle, reach, direction, speed * 0.7)
			if act == Act.THROW:
				_wave(direction)
				open_return(direction)
		Act.BURST:
			var wide := _slam_reach()
			open_return(Vector2.ZERO)
			_stir(Vector2.ZERO, 180.0, wide, Vector2.ZERO, slam_speed * _strength)
			for body in _around(wide):
				var away: Vector2 = body.global_position - player.global_position
				var near := 1.0 - 0.5 * clampf(away.length() / wide, 0.0, 1.0)
				# Things on his level are thrown up as well as out. Things under a thin floor skitter outwards.
				var push := (away.normalized() + Vector2(0.0, -0.8)).normalized()
				if away.y > 8.0:
					push = Vector2(0.95 if away.x >= 0.0 else -0.95, -0.3)
				_shove(body, push * slam_speed * _strength * near, 1.0 + 4.0 * _strength * near)
			var burst := CoreBurst.new()
			burst.outward = true
			burst.share = wide / slam_reach
			burst.position = player.position + CENTRE + Vector2(0, -3)
			player.add_sibling(burst)
			player.get_node("Camera").shake(1.5 + 2.5 * _strength)
			for i in 24:
				var side := 1.0 if i % 2 else -1.0
				player.specks.add(player.global_position + Vector2(side * randf_range(8, 20), -2), Vector2(side * randf_range(60, 240), randf_range(-50, -5)), player.DUST_COLOR, 0.5, 0.0, 2.0)
		Act.SMASH:
			_smash()
		Act.IMBUE:
			_imbue()


## Blows about anything light that drifts, such as spores.
func _stir(cone: Vector2, half_angle: float, distance: float, push: Vector2, speed: float) -> void:
	player.get_tree().call_group(&"drifting", &"stir", player.global_position + CENTRE, cone, deg_to_rad(half_angle), distance, push, speed)


## Both fists into the floor. It throws weak things near him out to the sides and slightly up.
func _smash() -> void:
	var wide := smash_reach * lerpf(0.6, 1.0, _strength)
	for body in _around(wide):
		var away: Vector2 = body.global_position - player.global_position
		if absf(away.y) > 34.0:
			continue
		var side := signf(away.x) if absf(away.x) > 2.0 else float(player.facing)
		_shove(body, Vector2(side, -0.5).normalized() * smash_speed * lerpf(0.5, 1.0, _strength), 1.0 + 2.0 * _strength)
	var burst := CoreBurst.new()
	burst.against_surface = true
	burst.share = lerpf(0.7, 1.6, _strength)
	burst.position = player.position
	player.add_sibling(burst)
	player.get_node("Camera").shake(2.0 + 5.0 * _strength)
	for i in int(lerpf(12.0, 34.0, _strength)):
		var side := 1.0 if i % 2 else -1.0
		player.specks.add(player.global_position + Vector2(side * randf_range(4, 18), -2), Vector2(side * randf_range(20, 190), randf_range(-130, -15)), player.DUST_COLOR, 0.55, 0.0, 2.0)
	for floor_piece in _underfoot():
		floor_piece.smashed(_strength)


## Floors under his feet that can be broken.
func _underfoot() -> Array[Node2D]:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = RectangleShape2D.new()
	query.shape.size = Vector2(12, 4)
	query.transform = Transform2D(0.0, player.global_position + Vector2(0, 2))
	query.collision_mask = 1
	var found: Array[Node2D] = []
	for hit in player.get_world_2d().direct_space_state.intersect_shape(query, 8):
		if hit.collider.has_method(&"smashed"):
			found.append(hit.collider)
	return found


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


## The rings that fly out from his hands.
func _wave(way: Vector2) -> void:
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


## True when there is more wall between two points than the core, or a blast, gets through.
func walled_off(from: Vector2, to: Vector2) -> bool:
	return _wall_between(from, to) > thin_wall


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
		# Things too strong for him to lift only get a faint one.
		body.core_outline(0.35 if body is Enemy and (body.too_strong() or body.unstoppable()) else 1.0)


## Grit lifts off the floor around him.
func _raise_grit(delta: float) -> void:
	_speck_timer -= delta
	if _speck_timer <= 0.0:
		_speck_timer = lerpf(0.07, 0.025, strength_share())
		player.specks.add(player.global_position + Vector2(randf_range(-32, 32), -1), Vector2(0, randf_range(-60, -25)), player.TRAIL_COLOR, 0.7, 0.0, 2.0 if randf() < 0.4 else 1.0)


# --- Absorbing

## Shots and electricity call this as they travel. Returns true if the absorb has taken hold of them,
## and then they should remove themselves. Nothing else can be absorbed.
## Once he can hold no more, it takes nothing else in, and shots get through.
func draw_in(from: Vector2, size: float, colour: Color, kind := &"fire", units := 1.0) -> bool:
	if mode != Mode.ABSORB or not in_cone(from):
		return false
	if not stored.takes(kind, _incoming_units):
		return false
	energy.drain(absorb_cost)
	_incoming += 1
	_incoming_units += units
	var shot := DrawnShot.catch_at(from, size, colour, self)
	shot.kind = kind
	shot.units = units
	player.add_sibling(shot)
	return true


func in_cone(point: Vector2) -> bool:
	var away := point - (player.global_position + CENTRE)
	return away.length() <= absorb_reach and absf(way.angle_to(away)) <= deg_to_rad(absorb_angle * 0.5)


## He aims with the stick, in 16 directions. With it centred he faces ahead.
func _aim_absorb() -> void:
	var stick: Vector2 = player._stick()
	if stick == Vector2.ZERO:
		way = Vector2(player.facing, 0)
		return
	way = Vector2.from_angle(snappedf(stick.angle(), STEP))
	if absf(way.x) > 0.1:
		player.facing = int(signf(way.x))


## Sends one shot's worth of what he has stored the way he is aiming.
func _shoot() -> void:
	if _shot_wait > 0.0:
		return
	var kind := stored.kind
	if kind in Elements.STREAMS:
		_streaming = kind
		_stream_least = STREAM_LEAST
		return
	if not stored.use(1.0):
		return
	_shot_wait = shoot_gap
	var aim := way
	match kind:
		Elements.PLASMA:
			aim = _helped(way)
			player.add_sibling(EnergyShot.fire(_muzzle(), aim))
		Elements.SPORES:
			SporeCloud.puff(player, _muzzle(), aim)
		Elements.STORM:
			Storm.call_up(player)
		_:
			player.add_sibling(ThrownShot.throw(_muzzle(), aim, kind, _mark(aim)))
	impact = 0.1
	player.get_node("Camera").shake(1.2)
	if not player.is_on_floor():
		# It kicks him back a little in the air.
		player.velocity -= aim * 45.0
	for i in 10:
		player.specks.add(hand(), (aim + Vector2.from_angle(randf() * TAU) * 0.5) * randf_range(30, 130), Elements.COLOURS[kind], 0.3, 0.0, 2.0)


## Flame, electricity and water come out for as long as he holds B, and at least for a moment.
func _keep_streaming(delta: float) -> void:
	_stream_least -= delta
	var kind := _streaming
	if stored.kind != kind or (_stream_least <= 0.0 and not Input.is_action_pressed(&"core")) or not stored.use(stream_rate * delta):
		_streaming = &""
		return
	impact = 0.1
	var aim := _helped(way) if kind == Elements.ELECTRIC else way
	_stream.feed(_muzzle(), aim, kind, delta)
	if not player.is_on_floor():
		player.velocity -= aim * STREAM_KICK[kind] * delta


## Draws energy from things in the world: fires, water, spores, wrecks and power boxes (SourceArea has the list of methods).
## What he holds is never lost to something it can't mix with.
func _drink_from_sources(delta: float) -> void:
	_drink = maxf(_drink - delta, 0.0)
	_source = null
	for source in player.get_tree().get_nodes_in_group(&"sources"):
		for i in 24:
			var point := player.global_position + CENTRE + way.rotated([0.0, -0.3, 0.3][i % 3]) * (absorb_reach - 8.0 * (i / 3) - 2.0)
			var kind: StringName = source.source_at(point)
			if kind == &"" or walled_off(player.global_position + CENTRE, point):
				continue
			if stored.amount > 0.0 and kind != stored.kind and Elements.combine(stored.kind, kind) == &"":
				continue
			if not stored.takes(kind, _incoming_units):
				continue
			_source = source
			if _drink == 0.0 and draw_in(point, 4.0, Elements.BRIGHT[kind], kind, 1.0):
				_drink = DRINK_GAP
				source.drunk(point)
			return


## True while he is absorbing from this.
func drawing_from(source: Node) -> bool:
	return mode == Mode.ABSORB and _source == source


## Where things leave his hand. Aimed at a floor or wall close by, his hand can be inside it.
func _muzzle() -> Vector2:
	var from := player.global_position + CENTRE
	var hit := player.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, hand() + way * 3.0, 1, [player.get_rid()]))
	return hit.position - way * 3.0 if hit else hand()


## Everything he is holding becomes a power-up, in his weapon or in him.
func _imbue() -> void:
	if not stored.imbue():
		return
	player.power_ups.begin()
	if stored.in_weapon() != &"":
		player.armed = true
		player.peaceful = 0.0
	player.get_node("Camera").shake(1.2)
	for i in 22:
		player.specks.add(player.global_position + Vector2(player.facing * randf_range(4, 16), randf_range(-26, -12)), Vector2.from_angle(randf() * TAU) * randf_range(20, 100), Elements.BRIGHT[stored.weapon_kind] if i % 3 == 0 else Elements.COLOURS[stored.weapon_kind], 0.45, 0.0, 2.0)


## Bends his aim to the enemy nearest to it, if there is one close to where he points.
func _helped(aim: Vector2) -> Vector2:
	var best := aim
	var least := deg_to_rad(shoot_help)
	for enemy: Enemy in player.get_tree().get_nodes_in_group(&"enemies"):
		if enemy.state == Enemy.State.DEAD:
			continue
		var away: Vector2 = enemy.global_position + Vector2(0, -enemy.body_size.y * 0.5) - hand()
		if away.length() < 300.0 and absf(aim.angle_to(away)) < least and not walled_off(hand(), hand() + away):
			least = absf(aim.angle_to(away))
			best = away.normalized()
	return best


## The enemy he is most nearly aiming at, for things he throws in an arc. INF if there is none.
func _mark(aim: Vector2) -> Vector2:
	var best := Vector2.INF
	var least := deg_to_rad(throw_help)
	for enemy: Enemy in player.get_tree().get_nodes_in_group(&"enemies"):
		if enemy.state == Enemy.State.DEAD:
			continue
		var spot: Vector2 = enemy.global_position + Vector2(0, -enemy.body_size.y * 0.5)
		var away := spot - hand()
		if away.length() < 230.0 and absf(aim.angle_to(away)) < least and not walled_off(hand(), spot):
			least = absf(aim.angle_to(away))
			best = spot
	return best


## Every push opens a moment when it can knock shots back. Zero means all round him.
func open_return(way: Vector2) -> void:
	_returning = return_window
	_return_way = way


## Shots that can be knocked back call this as they travel. Zero means this one wasn't.
## Otherwise it is the way the push sends it.
func knock_back(point: Vector2) -> Vector2:
	if player.melee.cuts(point):
		# A swing with plasma in it bats them back.
		returned += 1
		player.get_node("Camera").shake(1.5)
		return Vector2(player.facing, 0)
	if _returning <= 0.0:
		return Vector2.ZERO
	var centre := player.global_position + CENTRE
	var away := point - centre
	if away.length() > return_reach or _wall_between(centre, point) > thin_wall:
		return Vector2.ZERO
	# Very close ones only need to be on the side he pushes.
	if _return_way != Vector2.ZERO and absf(_return_way.angle_to(away)) > deg_to_rad(55.0 if away.length() > 12.0 else 90.0):
		return Vector2.ZERO
	returned += 1
	# Good timing costs him nothing.
	energy.gain(tap_cost)
	player.get_node("Camera").shake(1.5)
	return _return_way if _return_way != Vector2.ZERO else away.normalized()


## Called as each one reaches his hand.
func take_in(shot: DrawnShot) -> void:
	_incoming = maxi(_incoming - 1, 0)
	_incoming_units = maxf(_incoming_units - shot.units, 0.0)
	absorbed += 1
	impact = 0.2
	player.gimer.gain(player.gimer.absorb_gain)
	if stored.add(shot.kind, shot.units):
		# That is all he can hold.
		for i in 26:
			var out := Vector2.from_angle(TAU * i / 26.0)
			player.specks.add(hand() + out * 3.0, out * 120.0, Color(1, 1, 1, 0.95), 0.3, 0.0, 2.0)
	if stored.combined > 0.3:
		# Two kinds have become one.
		player.get_node("Camera").shake(1.5)
		for i in 30:
			var out := Vector2.from_angle(TAU * i / 30.0)
			player.specks.add(hand(), out * (150.0 if i % 2 else 85.0), Elements.COLOURS[stored.kind], 0.45, 0.0, 2.0)
	for i in 9:
		player.specks.add(hand(), way.rotated(randf_range(-1.3, 1.3)) * randf_range(15, 70), player.gimer.LEAF if i % 2 else shot.colour, 0.4)


## Specks stream in to his palm from the whole of the cone.
func _suck(delta: float) -> void:
	_speck_timer -= delta
	if _speck_timer <= 0.0:
		_speck_timer = 0.016
		var half := deg_to_rad(absorb_angle * 0.5)
		player.specks.draw_in_from(hand(), hand() + way.rotated(randf_range(-half, half)) * randf_range(18.0, absorb_reach - 12.0), Color(0.86, 0.95, 0.94, 0.8))


# --- His pose

## The animation (without its side) and frame to draw.
func pose() -> Array:
	match mode:
		Mode.ABSORB:
			return [_absorb_sheet(), _steps_from_up(way) * 2 + int(impact > 0.05)]
		Mode.SMASH:
			return ["smashcharge", 0 if charge < 0.12 else 1 + int(charge_beat(200 if strength_share() < 1.0 else 70)) % 2]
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
		Act.BURST:
			return ["coreburst", 0 if _act_age < 0.09 else 1 if _act_age < 0.19 else 2 if _act_age < 0.34 else 3]
		Act.IMBUE:
			return ["imbue" if player.is_on_floor() else "imbueair", 0 if _act_age < 0.09 else 1 if _act_age < 0.18 else 2]
		Act.SMASH:
			return ["coreslam", 0 if _act_age < 0.08 else 1 if _act_age < 0.34 else 2]
	return ["corecharge", 0]


func charge_beat(period: int) -> float:
	return Time.get_ticks_msec() / float(period)
