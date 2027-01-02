extends CharacterBody2D
## Running, a standing jump, a running jump, the core push and the air dodge.
## In the air, `jump` dodges and `core` pushes. Attacks are in melee.gd.
## Tune the values in the Inspector.

## Sent as he starts to put his weapon away after a fight. `animated` is true when he is standing still and plays the
## animation, and false when it just fades. The sound effect goes here.
signal weapon_going_away(animated: bool)

@export_group("Run")
@export var run_speed := 150.0
## How quickly he reaches full speed, in pixels per second squared.
@export var acceleration := 1100.0
@export var friction := 1300.0
## Used when he pushes against his current direction.
@export var turn_acceleration := 2000.0
@export var air_acceleration := 800.0

@export_group("Jump")
## Peak height of each jump in pixels.
@export var standing_jump_height := 28.0
@export var running_jump_height := 26.0
@export var time_to_peak := 0.2
## Above 1, he falls faster than he rises.
@export var fall_multiplier := 1.5
## Below 1, he hangs briefly at the top of a held jump.
@export var peak_multiplier := 0.6
## Upward speed that is kept when jump is released early.
@export_range(0.0, 1.0) var release_cut := 0.45
@export var max_fall_speed := 400.0
## Extra forward speed at the start of a running jump.
@export var running_jump_boost := 20.0
## At or above this share of run_speed, a jump becomes a running jump.
@export_range(0.0, 1.0) var running_jump_threshold := 0.6

@export_group("Second jump")
## Jumping again straight after landing from a jump goes this much higher, in pixels.
@export var second_jump_extra := 25.0
## How long after landing he can still do it.
@export var second_jump_window := 0.13
## Length of the somersault. It is only visual, and speeds up if he lets go of jump early.
@export var second_flip_time := 0.34

@export_group("Core push")
## On: the stick points where his hands push, and he is thrown the other way.
## Off: the stick points where he wants to go.
@export var aim_where_he_pushes := true
## Pause while he shoves down with both hands. His aim is read when core is pressed.
@export var core_windup := 0.07
## How hard he is thrown when he pushes off a surface.
@export var push_off_speed := 624.0
## How hard he is thrown when he pushes against open air.
@export var air_recoil_speed := 200.0
## How long the direction is locked after the windup.
@export var core_launch_time := 0.17
## Share of the launch speed he keeps when control returns.
@export_range(0.0, 1.0) var core_exit_speed := 0.72
## How close a surface must be to push off it, measured from the edge of his body.
@export var push_off_radius := 18.0
## Extra reach when he is moving fast, as seconds of travel, so the timing stays fair.
@export var push_off_lead := 0.03
## How far the blast reaches from the middle of his body.
@export var blast_reach := 70.0
## Half the width of the blast, in degrees.
@export var blast_spread := 38.0
## Speed given to things right in front of his hands. Half as much at full reach.
@export var blast_speed := 380.0
## How quickly speed above run_speed fades in freefall.
@export var core_drag := 260.0
## Length of the somersault that ends the launch. It is only visual, so he can steer throughout.
@export var somersault_time := 0.3

@export_group("Skid")
## How quickly he slows when he presses down at core speed.
@export var skid_friction := 430.0
## He must be going at least this much faster than a normal run to skid.
@export var skid_speed_share := 1.1
## Under a low ceiling he keeps sliding at least this fast, so he always comes out the other side.
@export var low_gap_speed := 170.0

@export_group("Air dodge")
@export var dodge_distance := 54.0
## Used instead when no sideways direction is held.
@export var dodge_neutral_distance := 14.0
@export var dodge_time := 0.3
## Nothing can hurt him for this long from the start of the dodge.
@export var dodge_invulnerable_time := 0.24
## Strength of the faint trail he leaves. 0 turns it off.
@export_range(0.0, 1.0) var dodge_trail := 0.16

@export_group("Drop through")
## Falling speed as he slips through a thin floor.
@export var drop_speed := 50.0
## How long the roll through the floor takes to play.
@export var drop_time := 0.26
## Share of normal gravity while he rolls, so he finishes before he lands on the next floor down.
@export_range(0.0, 1.0) var drop_gravity := 0.5

@export_group("Weapon")
## He puts it away by himself after this long without fighting. 0 means never.
@export var put_away_after := 4.0

@export_group("Being hurt")
## How hard a hit throws him back and up.
@export var knock_back := Vector2(190, -170)
## He has no control for this long after a hit.
@export var knock_time := 0.24
## Nothing else can hurt him for this long after a hit.
@export var safe_time := 1.0
## Core energy for dodging through an attack.
@export var clean_dodge_gain := 20.0

@export_group("Forgiveness")
## Time after leaving a ledge when he can still jump.
@export var coyote_time := 0.09
## How long an early jump, core push press still counts.
@export var jump_buffer := 0.1
## Just above the ground, a press waits for the landing instead of dodging.
@export var landing_grace := 0.05

enum Core { READY, WINDUP, LAUNCH, FREEFALL }

const AIM_STEP := PI / 8.0
const BODY_CENTRE := Vector2(0, -13)
const AIM_DEADZONE := 0.35
const PEAK_SPEED := 45.0
## How long he holds the push pose after an open-air push.
const PUSH_HOLD := 0.14
## How far his upper body dips (1) or rises (-1) over his legs on each frame of the stride.
const STRIDE_BOB := [0, 1, 0, -1, 0, 1, 0, -1]
const STRIDE_RATE := 18.0
const TRAIL_COLOR := Color(1.0, 0.76, 0.34, 0.9)
const DUST_COLOR := Color(0.8, 0.86, 0.8, 0.85)
## How tall he is standing, and crouching or skidding.
const FULL_HEIGHT := 26.0
const LOW_HEIGHT := 17.0
const TWIST_FRAMES := 6
const GHOST_INTERVAL := 0.09
const SOMERSAULT_FRAMES := 6
const DROP_FRAMES := 8
## How long the weapon takes to fade when he is busy moving.
const PUT_AWAY_TIME := 0.2
## The animation for putting it away. His hand is empty from frame STOW_GONE.
const STOW_TIME := 0.5
const STOW_FRAMES := 6
const STOW_GONE := 4
## Sideways speed above which he falls and lands as if travelling.
const TRAVEL_SPEED := 60.0
## He counts as standing still below this speed.
const STILL_SPEED := 20.0
## How fast he falls with the drift power-up, and how much harder pushes throw him.
const DRIFT_FALL := 58.0
## Nothing else can hurt him for this long after his armour takes a hit.
const BLOCK_SAFE := 0.45
const DRIFT_PUSH := 1.22
const LAND_FRAME_TIME := 0.06

var facing := 1
var core := Core.READY
var core_direction := Vector2.UP
var dodge_ready := true
var dodge_direction := 1
var _dodge := 0.0
var _dodge_length := 0.0
var _ghost_timer := 0.0
var _hurt := 0.0
var _knocked := 0.0
var _safe := 0.0
var _dodge_paid := false
var dead := false
## Seconds since he died.
var dead_for := 0.0
var _drop := 0.0
## Thin floors he is passing through.
var _passing: Array[PhysicsBody2D] = []
var core_pushed_off := false
## Whether his weapon is out.
var armed := false
## Seconds since he last fought.
var peaceful := 0.0
var _putting_away := 0.0
var _stowing := false
## Holding down while standing still.
var crouching := false
## Sliding to a halt after pressing down at core speed. Moves that start from a skid can check this.
var skidding := false
## Ducked under something too low to stand up in.
var cramped := false
var _down_held := false
var _stride := 0.0
var _wall_stride := 0.0
var _speck_timer := 0.0
var _push_hold := 0.0
var _core_speed := 0.0
var _push_point := Vector2.ZERO
var _push_normal := Vector2.UP
var _core_timer := 0.0
var _core_buffer := 0.0
var _somersault := 0.0
var _flip_start := 0.0
## How far through the second jump's flip he is, from 0 to 1. At 1 it is over.
var _flip := 1.0
var _flip_rate := 0.0
## True while the jump he is in, or has just landed from, can lead to a second jump.
var _first_jump := false
var _second_jump_left := 0.0
var _jumped_from := 0.0
var _coyote := 0.0
var _buffer := 0.0
var _rising_jump := false
var _air_animation := &"jump"
var _air_time := 0.0
var _land_time := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var weapon: Node2D = $Weapon
@onready var melee: Node = $Melee
@onready var core_speed: Node = $CoreSpeed
@onready var wall: Node = $WallMoves
@onready var specks: Specks = $Specks
@onready var power: Node = $CorePower
@onready var energy: Node = $CoreEnergy
@onready var stored: StoredEnergy = $StoredEnergy
@onready var health: Node = $Health
@onready var gimer: Node = $Gimer
@onready var legs: Sprite2D = $Legs
@onready var travel: Travel = $Travel
@onready var power_ups: PowerUps = $PowerUps
@onready var _body_shape: CollisionShape2D = $Collision


func _ready() -> void:
	_body_shape.shape = _body_shape.shape.duplicate()
	add_to_group(&"player")
	_add_sprites()
	# Loose objects are on a layer of their own.
	collision_mask |= 4


func _physics_process(delta: float) -> void:
	var direction := signf(Input.get_axis(&"move_left", &"move_right"))
	var was_on_floor := is_on_floor()
	if dead:
		_lie_dead(delta)
		return

	_coyote = coyote_time if was_on_floor else maxf(_coyote - delta, 0.0)
	_buffer = jump_buffer if Input.is_action_just_pressed(&"jump") else maxf(_buffer - delta, 0.0)

	_core_buffer = jump_buffer if Input.is_action_just_pressed(&"core") else maxf(_core_buffer - delta, 0.0)

	_stop_passing()
	if (power.mode == power.Mode.CHARGE or power.mode == power.Mode.SMASH) and _buffer > 0.0:
		# Jumping gets him out of it.
		power.cancel()
	power.tick(was_on_floor, delta)
	if power.absorbing():
		# B shoots, and nothing else, until he lets go.
		_core_buffer = 0.0
		_buffer = 0.0
		melee.forget_press()
	melee.tick(direction, was_on_floor, delta)
	cramped = _is_low() and test_move(global_transform, Vector2(0.0, LOW_HEIGHT - FULL_HEIGHT))
	_skid(direction, was_on_floor)
	_crouch(direction, was_on_floor)

	var free: bool = _knocked <= 0.0 and not melee.roots_him() and not power.busy() and _dodge <= 0.0 and core != Core.WINDUP and core != Core.LAUNCH
	gimer.tick(free and not melee.active and not skidding and not cramped and not wall.on_wall(), was_on_floor, delta)
	free = free and not gimer.busy()
	travel.tick(_knocked <= 0.0 and not gimer.busy() and not power.busy() and not skidding and not cramped and _dodge <= 0.0 and core != Core.WINDUP and core != Core.LAUNCH and wall.mode != wall.Mode.LEDGE, delta)
	free = free and travel.mode != Travel.Mode.CLIMB and travel.mode != Travel.Mode.SWING
	if free and Input.is_action_pressed(&"absorb") and not skidding and not cramped and melee.can_cancel() and wall.mode != wall.Mode.LEDGE and power.start_absorb():
		# It cuts short a flip, a wall slide or the end of a core push.
		free = false
		wall.let_go()
		_somersault = 0.0
		_flip = 1.0
		_push_hold = 0.0
		_drop = 0.0
	wall.tick(was_on_floor, free and not travel.busy() and not melee.active and not skidding and not crouching, delta)
	core_speed.costless = power_ups.on(Elements.FLASH)
	core_speed.tick(free and direction != 0.0 and not skidding and (not is_on_wall() or wall.mode == wall.Mode.RUN) and wall.mode != wall.Mode.CLING, delta)

	if _knocked > 0.0:
		_knocked -= delta
		if not was_on_floor:
			_fall(delta)
	elif gimer.busy():
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		if not was_on_floor:
			_fall(delta)
	elif wall.mode == wall.Mode.LEDGE:
		_somersault = 0.0
		_flip = 1.0
		_push_hold = 0.0
		_drop = 0.0
		_rising_jump = false
		wall.climb(delta)
	elif power.busy():
		# Absorbing in the air, he carries on the way he was going.
		velocity.x = move_toward(velocity.x, 0.0, (friction if was_on_floor or not power.absorbing() else 60.0) * delta)
		if not was_on_floor:
			_fall(delta)
	elif melee.dashing():
		velocity.x = facing * melee.dash_speed()
	elif melee.roots_him():
		velocity.x = move_toward(velocity.x, 0.0, friction * 0.5 * delta)
	elif _dodge > 0.0:
		_dodge_step(delta)
	elif core == Core.WINDUP or core == Core.LAUNCH:
		_core_step(delta)
	elif travel.busy():
		_somersault = 0.0
		_flip = 1.0
		_push_hold = 0.0
		_drop = 0.0
		travel.move(delta)
		if travel.mode == Travel.Mode.SWIM and _core_buffer > 0.0 and not was_on_floor and core == Core.READY and energy.spend(power.air_push_cost):
			_core_start()
	else:
		if wall.on_wall():
			wall.move(delta)
			_somersault = 0.0
			_flip = 1.0
			_push_hold = 0.0
			_rising_jump = false
		else:
			_move(direction, was_on_floor, delta)
		if not was_on_floor and not wall.on_wall():
			_fall(delta * melee.gravity_share() * (drop_gravity if _drop > 0.0 else 1.0))
		if _buffer > 0.0 and was_on_floor and Input.get_axis(&"aim_up", &"aim_down") > 0.6 and melee.can_cancel() and _drop_through():
			pass
		elif cramped:
			pass
		elif _buffer > 0.0 and _coyote > 0.0:
			_jump(direction)
		elif _buffer > 0.0 and wall.can_jump() and melee.can_cancel():
			_wall_jump()
		elif not melee.can_cancel():
			pass
		elif _core_buffer > 0.0 and was_on_floor:
			_core_buffer = 0.0
			if not skidding:
				power.start(crouching or Input.get_axis(&"aim_up", &"aim_down") > 0.7)
		elif _core_buffer > 0.0 and core == Core.READY and not was_on_floor:
			_core_buffer = 0.0
			if energy.spend(power.air_push_cost):
				_core_start()
		elif _buffer > 0.0 and dodge_ready and not was_on_floor and not _about_to_land():
			_dodge_start()
	if _rising_jump and velocity.y < 0.0 and not Input.is_action_pressed(&"jump"):
		velocity.y *= release_cut
		_rising_jump = false
		_hurry_flip()

	if wall.mode != wall.Mode.LEDGE:
		move_and_slide()

	if is_on_floor():
		if not was_on_floor:
			_land_time = LAND_FRAME_TIME * 2.0
			_second_jump_left = second_jump_window if _first_jump else 0.0
			_first_jump = false
			_flip = 1.0
			_rising_jump = false
		if core != Core.WINDUP:
			core = Core.READY
		dodge_ready = true
		melee.air_ready = true
		_dodge = 0.0
		_air_time = 0.0
	else:
		if was_on_floor and velocity.y >= 0.0:
			# He walked off a ledge.
			_air_animation = _jump_type(direction)
		_air_time += delta
	_land_time = maxf(_land_time - delta, 0.0)
	_second_jump_left = maxf(_second_jump_left - delta, 0.0)
	_flip = minf(_flip + _flip_rate * delta, 1.0)
	_somersault = maxf(_somersault - delta, 0.0)
	_hurt = maxf(_hurt - delta, 0.0)
	_safe = maxf(_safe - delta, 0.0)
	_drop = 0.0 if is_on_floor() else maxf(_drop - delta, 0.0)
	_push_hold = maxf(_push_hold - delta, 0.0)
	_animate(direction)
	_leave_specks(delta)
	_rest_weapon(delta)
	sprite.modulate *= power_ups.tint()
	weapon.burn(stored.in_weapon(), stored.weapon_left, delta)
	weapon.follow(sprite, armed, _weapon_tint())


func _move(direction: float, on_floor: bool, delta: float) -> void:
	# In the air he keeps facing the same way, so attacks can go behind him.
	if wall.forced():
		return
	if skidding:
		var slowest := facing * low_gap_speed if cramped else 0.0
		if not cramped or absf(velocity.x) > low_gap_speed:
			velocity.x = move_toward(velocity.x, slowest, skid_friction * (0.3 if power_ups.on(Elements.WATER) else 1.0) * delta)
		else:
			velocity.x = slowest
		return
	if direction != 0.0 and on_floor and not melee.active:
		facing = int(direction)
	if crouching:
		# He can turn, but not creep along. That would let him into low gaps without a skid.
		direction = 0.0
	var rate := air_acceleration
	if on_floor:
		if direction == 0.0:
			rate = friction
		elif velocity.x * direction < 0.0:
			rate = turn_acceleration
		else:
			rate = acceleration
	# Keep the running jump boost while he holds forward in the air.
	var top_speed: float = run_speed * core_speed.multiplier()
	if not on_floor and velocity.x * direction > top_speed:
		if core == Core.FREEFALL or velocity.x * direction > run_speed + running_jump_boost:
			velocity.x = move_toward(velocity.x, direction * top_speed, core_drag * (0.35 if power_ups.on(Elements.SPORES) else 1.0) * delta)
		return
	velocity.x = move_toward(velocity.x, direction * top_speed, rate * delta)


func _gravity() -> float:
	return 2.0 * standing_jump_height / (time_to_peak * time_to_peak)


func _fall(delta: float) -> void:
	var multiplier := 1.0
	if absf(velocity.y) < PEAK_SPEED and Input.is_action_pressed(&"jump"):
		multiplier = peak_multiplier
	elif velocity.y > 0.0:
		multiplier = fall_multiplier
	var fastest := max_fall_speed
	if travel.pool:
		multiplier *= 0.25
		fastest = 40.0
	elif power_ups.on(Elements.SPORES) and velocity.y > 0.0:
		# He drifts down.
		multiplier *= 0.5
		fastest = DRIFT_FALL
	velocity.y = minf(velocity.y, fastest) if velocity.y > fastest and fastest < max_fall_speed else minf(velocity.y + _gravity() * multiplier * delta, fastest)


func _jump_type(direction: float) -> StringName:
	var fast := velocity.x * direction >= run_speed * running_jump_threshold
	return &"runjump" if direction != 0.0 and fast else &"jump"


func _jump(direction: float) -> void:
	_air_animation = _jump_type(direction)
	var height := standing_jump_height
	if _air_animation == &"runjump":
		height = running_jump_height
		velocity.x += direction * running_jump_boost
	# A second jump doesn't lead to a third. The one after it is a first jump again.
	_first_jump = _second_jump_left <= 0.0
	_jumped_from = global_position.y
	if not _first_jump:
		height += second_jump_extra
		# Going sideways he somersaults. Straight up, it looks like any other jump.
		_flip = 0.0 if direction != 0.0 or absf(velocity.x) > TRAVEL_SPEED else 1.0
		_flip_rate = 1.0 / second_flip_time
	_second_jump_left = 0.0
	velocity.y = -sqrt(2.0 * _gravity() * height)
	_rising_jump = true
	_air_time = 0.0
	_buffer = 0.0
	_coyote = 0.0


## After a short hop he has less time in the air, so he turns over faster and still lands on his feet.
func _hurry_flip() -> void:
	if _flip >= 1.0:
		return
	var up := -velocity.y / _gravity()
	var height := (global_position.y - _jumped_from) * -1.0 + velocity.y * velocity.y / (2.0 * _gravity())
	var down := sqrt(maxf(2.0 * height / (_gravity() * fall_multiplier), 0.0))
	_flip_rate = maxf(_flip_rate, (1.0 - _flip) / maxf(up + down - 0.03, 0.1))


## Down and jump on a thin floor slips him through it. Returns false if the floor is solid.
func _drop_through() -> bool:
	var thin: Array[PhysicsBody2D] = []
	var strip := RectangleShape2D.new()
	strip.size = Vector2(9.0, 2.0)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = strip
	query.transform = Transform2D(0.0, global_position + Vector2(0.0, 1.5))
	query.collision_mask = 1
	query.exclude = [get_rid()]
	for found in get_world_2d().direct_space_state.intersect_shape(query):
		var body := found.collider as PhysicsBody2D
		if body == null or body.get(&"one_way") != true:
			# Part of him is on something solid.
			return false
		thin.append(body)
	if thin.is_empty():
		return false
	for body in thin:
		add_collision_exception_with(body)
		_passing.append(body)
	skidding = false
	crouching = false
	_first_jump = false
	_drop = drop_time
	_buffer = 0.0
	_coyote = 0.0
	_air_time = 0.0
	_rising_jump = false
	_air_animation = &"jump"
	velocity.y = drop_speed
	position.y += 1.0
	return true


## Thin floors become solid again once his head is through, or he is clear of them.
func _stop_passing() -> void:
	for body in _passing.duplicate():
		if is_instance_valid(body):
			var area := Rect2(body.global_position, body.size).grow_individual(6.0, 0.0, 6.0, 0.0)
			if area.intersects(Rect2(global_position + Vector2(0.0, -FULL_HEIGHT), Vector2(0.1, FULL_HEIGHT))):
				continue
			remove_collision_exception_with(body)
		_passing.erase(body)


func _wall_jump() -> void:
	_first_jump = false
	_buffer = 0.0
	_coyote = 0.0
	_air_time = 0.0
	_rising_jump = false
	_air_animation = &"runjump"
	melee.cancel()
	if wall.jump():
		_refresh_air_moves()


## Gives back everything he can do once per airtime.
func _refresh_air_moves() -> void:
	dodge_ready = true
	melee.air_ready = true
	if core == Core.FREEFALL:
		core = Core.READY


func _about_to_land() -> bool:
	return velocity.y > 0.0 and test_move(global_transform, Vector2(0.0, velocity.y * landing_grace))


## The stick's direction, or zero when it is near the centre.
func _stick() -> Vector2:
	var stick := Vector2(
		Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"aim_up", &"aim_down")
	)
	return Vector2.ZERO if stick.length() < AIM_DEADZONE else stick.normalized()


## Called by anything that needs his hands free at once, such as talking.
func put_weapon_away() -> void:
	armed = false
	_putting_away = 0.0


## Counts how long it is since he fought, and then puts his weapon away. Standing still, he does it with a
## short animation. Otherwise it fades out of his hand.
func _rest_weapon(delta: float) -> void:
	if melee.active or gimer.busy() or _safe > 0.0 or stored.in_weapon() != &"" or travel.mode == Travel.Mode.SWING or (armed and _enemy_near()):
		peaceful = 0.0
		_putting_away = 0.0
		return
	if _putting_away > 0.0 and _stowing:
		if _standing_idle():
			_putting_away += delta
			if _putting_away >= STOW_TIME * STOW_GONE / STOW_FRAMES:
				armed = false
			if _putting_away >= STOW_TIME:
				_putting_away = 0.0
			return
		# He moved. If it was still in his hand, it fades from there.
		_stowing = false
		_putting_away = 0.001 if armed else 0.0
	if not armed:
		peaceful = 0.0
		_putting_away = 0.0
		return
	peaceful += delta
	if put_away_after <= 0.0 or peaceful < put_away_after or power.busy() or core == Core.WINDUP or core == Core.LAUNCH:
		_putting_away = 0.0
		return
	if _putting_away == 0.0:
		_stowing = _standing_idle()
		weapon_going_away.emit(_stowing)
	_putting_away += delta
	if not _stowing and _putting_away >= PUT_AWAY_TIME:
		put_weapon_away()


func _standing_idle() -> bool:
	return is_on_floor() and absf(velocity.x) < STILL_SPEED and Input.get_axis(&"move_left", &"move_right") == 0.0 and _land_time <= 0.0 and not crouching and not skidding and not power.busy() and not wall.on_wall() and _knocked <= 0.0


func _enemy_near() -> bool:
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy.fighting() and enemy.global_position.distance_to(global_position) < 260.0:
			return true
	return false


func can_attack() -> bool:
	return travel.mode != Travel.Mode.CLIMB and travel.mode != Travel.Mode.SWING and not skidding and _knocked <= 0.0 and not gimer.busy() and not power.busy() and wall.mode != wall.Mode.LEDGE and _dodge <= 0.0 and core != Core.WINDUP and core != Core.LAUNCH


func wants_to_jump() -> bool:
	return _buffer > 0.0


func attack_started(in_air: bool) -> void:
	armed = true
	_somersault = 0.0
	_flip = 1.0
	_drop = 0.0
	_push_hold = 0.0
	if in_air:
		velocity.y = minf(velocity.y, 20.0)


## Bounces him off something he struck from above, and gives back his air moves.
func pogo(speed: float) -> void:
	velocity.y = -speed
	_first_jump = false
	_rising_jump = false
	_air_time = 0.0
	dodge_ready = true
	if core == Core.FREEFALL:
		core = Core.READY
		_air_animation = &"jump"


func _is_low() -> bool:
	return (_body_shape.shape as RectangleShape2D).size.y < FULL_HEIGHT


## Pressing down at core speed starts a skid, which carries on until he stops, jumps or leaves the floor.
## If he ends up still under a low ceiling, pressing a direction slides him out.
func _skid(direction: float, on_floor: bool) -> void:
	var down := Input.get_axis(&"aim_up", &"aim_down") > 0.72
	var pressed := down and not _down_held
	_down_held = down
	if skidding:
		skidding = on_floor and absf(velocity.x) >= STILL_SPEED and not is_on_wall() and (cramped or not wants_to_jump())
	elif cramped and on_floor and direction != 0.0 and not melee.active and not test_move(global_transform, Vector2(direction * 2.0, 0.0)):
		skidding = true
		facing = int(direction)
		velocity.x = direction * low_gap_speed
	elif pressed and on_floor and absf(velocity.x) > run_speed * (0.7 if power_ups.on(Elements.WATER) else skid_speed_share) and not melee.roots_him():
		skidding = true
		facing = int(signf(velocity.x))
		melee.cancel()


func _crouch(direction: float, on_floor: bool) -> void:
	var low_attack: bool = melee.active and melee.attack == &"low"
	var holding := Input.get_axis(&"aim_up", &"aim_down") > 0.7 and absf(Input.get_axis(&"move_left", &"move_right")) < 0.4
	crouching = on_floor and not skidding and not power.busy() and not gimer.busy() and _knocked <= 0.0 and (low_attack or cramped or (holding and not melee.active and absf(velocity.x) < STILL_SPEED and core == Core.READY))
	var height := LOW_HEIGHT if crouching or skidding or cramped else FULL_HEIGHT
	var shape: RectangleShape2D = _body_shape.shape
	if shape.size.y != height:
		shape.size.y = height
		_body_shape.position.y = -height / 2.0


## Turns sheets into animations. Attacks become <attack>_near and <attack>_far.
func _add_sprites() -> void:
	var sheets := {&"dash": "dash", &"droproll": "droproll", &"heal": "heal"}
	for attack: StringName in melee.ATTACKS.keys() + [&"crouch", &"skid", &"hurt", &"death"]:
		for side: String in ["near", "far"]:
			var animation := StringName("%s_%s" % [attack, side])
			sheets[animation] = "melee/%s" % animation
	for pose: String in ["wallpush", "cling", "wallclimb", "walljump", "ledge"]:
		for side: String in ["near", "far"]:
			sheets[StringName("%s_%s" % [pose, side])] = "wall/%s_%s" % [pose, side]
	for pose: String in ["corecharge", "corelift", "corethrow", "corepull", "coreslam", "coretap", "coreabsorb", "coreabsorbair", "coreburst", "smashcharge", "imbue", "imbueair", "stow", "vineswing"]:
		for side: String in ["near", "far"]:
			sheets[StringName("%s_%s" % [pose, side])] = "core/%s_%s" % [pose, side]
	var frames := sprite.sprite_frames
	for animation: StringName in sheets:
		if frames.has_animation(animation):
			continue
		var sheet: Texture2D = load("res://assets/hero/%s.png" % sheets[animation])
		frames.add_animation(animation)
		for i in sheet.get_width() / 48:
			var cell := AtlasTexture.new()
			cell.atlas = sheet
			cell.region = Rect2(i * 48, 0, 48, 48)
			frames.add_frame(animation, cell)


## Core speed's trail, and dust from his heel while he skids.
func _leave_specks(delta: float) -> void:
	_speck_timer -= delta
	if _speck_timer > 0.0:
		return
	var back := -signf(velocity.x)
	if wall.on_wall():
		var foot := global_position + Vector2(wall.side * 4.0, -4.0)
		if wall.mode == wall.Mode.RUN and core_speed.active:
			_speck_timer = 0.02
			var out := randf() * randf() * 16.0
			specks.add(foot + Vector2(-wall.side * out, 0.0), Vector2(0.0, randf_range(5.0, 30.0)), TRAIL_COLOR, 0.55, out, 2.0 if out < 8.0 else 1.0)
		elif wall.mode == wall.Mode.CLING and velocity.y > 10.0:
			_speck_timer = 0.03 if wall.fast else 0.09
			specks.add(foot + Vector2(0.0, -6.0), Vector2(-wall.side * randf_range(4.0, 26.0), randf_range(-50.0, -10.0)), DUST_COLOR, 0.4)
	elif melee.dashing():
		_speck_timer = 0.015
		specks.add(global_position + Vector2(-facing * randf_range(4.0, 12.0), -2.0), Vector2(-facing * randf_range(10.0, 70.0), randf_range(-45.0, -5.0)), DUST_COLOR, 0.4, 0.0, 2.0)
	elif core_speed.active:
		_speck_timer = 0.02
		# Most start low, near his feet.
		var height := randf() * randf() * 18.0
		specks.add(global_position + Vector2(back * 4.0, -2.0 - height), Vector2(back * randf_range(5.0, 30.0), 0.0), TRAIL_COLOR, 0.55, height, 2.0 if height < 9.0 else 1.0)
	elif skidding:
		_speck_timer = 0.02
		for i in 2:
			specks.add(global_position + Vector2(-back * randf_range(8.0, 14.0), -3.0), Vector2(-back * randf_range(20.0, 110.0), randf_range(-80.0, -15.0)), DUST_COLOR, 0.55, 0.0, 3.0 if i == 0 else 2.0)


## Charged swings glow.
func _weapon_tint() -> Color:
	if melee.active and not melee.charging and melee.charge_share() > 0.0:
		return Color.WHITE.lerp(Color(1.0, 0.74, 0.28), melee.charge_share())
	var tint := sprite.modulate
	if _putting_away > 0.0 and not _stowing:
		tint.a *= clampf(1.0 - _putting_away / PUT_AWAY_TIME, 0.0, 1.0)
	return tint


func is_invulnerable() -> bool:
	return _dodge > 0.0 and dodge_time - _dodge < dodge_invulnerable_time


## The space his body takes up, for attacks to check against.
func body_area() -> Rect2:
	var height := (_body_shape.shape as RectangleShape2D).size.y
	return Rect2(global_position + Vector2(-5.0, -height), Vector2(10.0, height))


## True while enemies can't see him.
func unseen() -> bool:
	return power_ups.on(Elements.SMOKE)


## Called by anything that hurts him. `from` is where it came from, so he is thrown the other way.
## `by` is the enemy that did it, and `kind` is its kind of energy, if it has one.
## Returns false if he dodged it, or was still safe from the last one. Red attacks can't be dodged.
## Shots and electricity should ask power.draw_in() first.
func take_hit(from := Vector2.INF, damage := 1.0, undodgeable := false, by: Node2D = null, kind := &"") -> bool:
	if dead or _safe > 0.0:
		return false
	if is_invulnerable() and not undodgeable:
		if not _dodge_paid:
			_dodge_paid = true
			energy.gain(clean_dodge_gain)
			for i in 10:
				specks.add(global_position + BODY_CENTRE, Vector2.from_angle(randf() * TAU) * randf_range(20, 80), Color(0.6, 0.95, 0.9, 0.9), 0.4)
		return false
	if power_ups.blocks(by, kind):
		_safe = BLOCK_SAFE
		return true
	_first_jump = false
	_hurt = 0.28
	_safe = safe_time
	_knocked = knock_time
	melee.cancel()
	power.cancel()
	gimer.cancel()
	wall.let_go()
	travel.let_go()
	skidding = false
	_dodge = 0.0
	_drop = 0.0
	_somersault = 0.0
	_flip = 1.0
	_push_hold = 0.0
	_rising_jump = false
	if core != Core.READY:
		core = Core.FREEFALL
	# He turns to face what hit him, and is thrown away from it.
	if from != Vector2.INF and absf(from.x - global_position.x) > 1.0:
		facing = int(signf(from.x - global_position.x))
	velocity = Vector2(-facing * knock_back.x, knock_back.y)
	$Camera.shake(2.0)
	health.lose(damage)
	if health.health <= 0.0:
		dead = true
		dead_for = 0.0
		armed = true
	return true


func _lie_dead(delta: float) -> void:
	dead_for += delta
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, friction * 0.4 * delta)
	else:
		_fall(delta)
	move_and_slide()
	sprite.modulate = Color(1.0, 0.4, 0.4) if dead_for < 0.25 else Color.WHITE
	sprite.position = Vector2.ZERO
	sprite.flip_h = facing < 0
	legs.visible = false
	# He reels until he lands, then his knees go and he falls back.
	_show(StringName("death_%s" % ("far" if facing < 0 else "near")), 0 if dead_for < 0.16 or not is_on_floor() and dead_for < 0.6 else clampi(1 + int((dead_for - 0.16) / 0.13), 1, 5))
	weapon.follow(sprite, armed, sprite.modulate)


## Brings him back at full health.
func revive() -> void:
	dead = false
	_hurt = 0.0
	_knocked = 0.0
	_safe = safe_time
	health.refill()
	stored.clear()
	stored.clear_weapon()


## Always level, to the left or right. With no sideways input he drifts
## slightly the way he faces.
func _dodge_start() -> void:
	var stick := _stick()
	var aimed := absf(stick.x) > 0.1
	dodge_direction = int(signf(stick.x)) if aimed else facing
	_dodge_length = dodge_distance if aimed else dodge_neutral_distance
	dodge_ready = false
	_dodge = dodge_time
	_dodge_paid = false
	_drop = 0.0
	_ghost_timer = 0.0
	_buffer = 0.0
	melee.cancel()
	_somersault = 0.0
	_flip = 1.0
	_rising_jump = false
	_dodge_velocity()


func _dodge_step(delta: float) -> void:
	_dodge = maxf(_dodge - delta, 0.0)
	_dodge_velocity()
	_ghost_timer -= delta
	if _ghost_timer <= 0.0:
		_ghost_timer = GHOST_INTERVAL
		_leave_ghost()


## Fast at first, then easing off, covering _dodge_length in total.
func _dodge_velocity() -> void:
	var speed := _dodge_length / dodge_time
	velocity = Vector2(dodge_direction * speed * lerpf(0.4, 1.6, _dodge / dodge_time), 0.0)


func _leave_ghost(colour := Color(0.55, 0.85, 1.0, dodge_trail)) -> void:
	var ghost := Sprite2D.new()
	ghost.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	ghost.centered = false
	ghost.offset = sprite.offset
	ghost.flip_h = sprite.flip_h
	ghost.position = position
	ghost.modulate = colour
	ghost.z_index = -1
	add_sibling(ghost)
	var fade := ghost.create_tween()
	fade.tween_property(ghost, "modulate:a", 0.0, 0.15)
	fade.tween_callback(ghost.queue_free)


## The way the push throws him, snapped to 16 directions. With no input he pushes down and goes up.
func _core_aim() -> Vector2:
	var stick := _stick()
	if stick == Vector2.ZERO:
		return Vector2.UP
	var aim := Vector2.from_angle(snappedf(stick.angle(), AIM_STEP))
	return -aim if aim_where_he_pushes else aim


## Looks for a surface in front of his hands: floor, wall or ceiling.
func find_push_off(launch: Vector2) -> bool:
	var closest := INF
	for side: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
		if side.dot(launch) > -0.3:
			continue
		var reach := push_off_radius + maxf(velocity.dot(side), 0.0) * push_off_lead
		var hit := move_and_collide(side * reach, true)
		if hit and hit.get_normal().dot(launch) > 0.3 and hit.get_travel().length() < closest:
			closest = hit.get_travel().length()
			_push_normal = hit.get_normal()
			_push_point = hit.get_position()
			if side.x == 0.0:
				_push_point.x = global_position.x
			else:
				_push_point.y = global_position.y - 10.0
	return closest < INF


func _core_start() -> void:
	core_direction = _core_aim()
	core_pushed_off = find_push_off(core_direction)
	_core_speed = (push_off_speed if core_pushed_off else air_recoil_speed) * (DRIFT_PUSH if power_ups.on(Elements.SPORES) else 1.0)
	melee.cancel()
	core = Core.WINDUP
	_first_jump = false
	_drop = 0.0
	_core_timer = core_windup
	_core_buffer = 0.0
	_rising_jump = false
	_air_animation = &"corejump"
	velocity = Vector2.ZERO
	if absf(core_direction.x) > 0.1:
		# Thrown by a surface, he turns to fly. In open air he keeps facing what he pushed.
		facing = int(signf(core_direction.x if core_pushed_off else -core_direction.x))


## Shoves everything pushable in front of his hands. Anything with a core_pushed method can react.
func _blast(push: Vector2) -> void:
	var centre := global_position + BODY_CENTRE
	get_tree().call_group(&"drifting", &"stir", centre, push, deg_to_rad(blast_spread), blast_reach, push, blast_speed)
	var circle := CircleShape2D.new()
	circle.radius = blast_reach
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, centre)
	query.exclude = [get_rid()]
	var space := get_world_2d().direct_space_state
	for found in space.intersect_shape(query):
		var body: Node2D = found.collider
		if not body.has_method(&"core_pushed"):
			continue
		var offset := body.global_position - centre
		if offset.length() > 20.0 and absf(push.angle_to(offset)) > deg_to_rad(blast_spread):
			continue
		# Walls block the blast.
		var ray := PhysicsRayQueryParameters2D.create(centre, body.global_position, 1, [get_rid()])
		var first := space.intersect_ray(ray)
		if first and first.collider is StaticBody2D:
			continue
		var share := clampf(offset.length() / blast_reach, 0.0, 1.0)
		body.core_pushed(push, blast_speed * lerpf(1.0, 0.5, share))


## The stick has no effect until this ends.
func _core_step(delta: float) -> void:
	_core_timer -= delta
	if core == Core.WINDUP:
		if _core_timer > 0.0:
			return
		core = Core.LAUNCH
		_core_timer = core_launch_time
		var burst := CoreBurst.new()
		burst.direction = _push_normal if core_pushed_off else core_direction
		burst.position = _push_point if core_pushed_off else position + BODY_CENTRE - core_direction * 8.0
		burst.against_surface = core_pushed_off
		add_sibling(burst)
		_blast(-core_direction)
		power.open_return(-core_direction)
	elif _core_timer <= 0.0 or is_on_ceiling() or is_on_wall():
		core = Core.FREEFALL
		_somersault = 0.0
		_flip = 1.0
		if not core_pushed_off:
			_push_hold = PUSH_HOLD
		elif core_direction.y < 0.1:
			# The flip picks up from the angle he was thrown at. No flip when thrown downwards.
			_flip_start = _core_frame() * 22.5 / 360.0
			_somersault = somersault_time * (1.0 - _flip_start)
		velocity = core_direction * _core_speed * core_exit_speed
		if is_on_ceiling():
			velocity.y = 0.0
		return
	velocity = core_direction * _core_speed


func _animate(direction: float) -> void:
	sprite.modulate = Color.WHITE
	sprite.position = Vector2.ZERO
	legs.visible = false
	if _safe > 0.0 and _safe <= safe_time and _hurt <= 0.0 and not power_ups.on(Elements.STORM) and int(_safe * 14.0) % 2 == 0:
		sprite.modulate = Color(1.0, 1.0, 1.0, 0.45)
	if _hurt > 0.0:
		sprite.modulate = Color(1.0, 0.4, 0.4)
	elif is_invulnerable():
		sprite.modulate = Color(0.72, 0.93, 1.0, 0.8)
	if _dodge > 0.0:
		sprite.flip_h = facing < 0
		_show(&"airtwist", mini(int((1.0 - _dodge / dodge_time) * TWIST_FRAMES), TWIST_FRAMES - 1))
		return
	var side := "far" if facing < 0 else "near"
	if _knocked > 0.0:
		sprite.flip_h = facing < 0
		_show(StringName("hurt_%s" % side), 0 if _knocked > knock_time * 0.4 else 1)
		return
	if gimer.busy():
		# He faces the screen, so the sprite is never flipped.
		sprite.flip_h = false
		_show(&"heal", gimer.frame())
		return
	_stride = fmod(_stride + STRIDE_RATE * clampf(absf(velocity.x) / run_speed, 0.45, 1.5) * get_physics_process_delta_time(), 8.0)
	if melee.active and melee.on_the_move():
		# His legs keep running on their own layer while his upper body swings.
		sprite.flip_h = facing < 0
		_show(StringName("%s_%s" % [melee.attack, side]), melee.frame)
		sprite.position.y = STRIDE_BOB[int(_stride)]
		legs.visible = true
		legs.frame = int(_stride)
		legs.flip_h = facing < 0
		return
	if power.busy():
		var pose: Array = power.pose()
		sprite.flip_h = facing < 0
		_show(StringName("%s_%s" % [pose[0], side]), pose[1])
		var beat := int(Time.get_ticks_msec() / 45)
		if power.mode == power.Mode.SMASH and power.strength_share() > 0.4:
			sprite.position.x = beat % 2
		if stored.flash > 0.0 or (power.mode == power.Mode.SMASH and power.strength_share() >= 1.0 and beat % 2 == 0):
			sprite.modulate = Color(2.2, 2.2, 2.2)
		return
	if travel.mode == Travel.Mode.CLIMB or travel.mode == Travel.Mode.SWING:
		var pose := travel.pose()
		sprite.flip_h = facing < 0
		_show(StringName("%s_%s" % [pose[0], side]), pose[1])
		return
	if _animate_wall(side):
		return
	if skidding:
		sprite.flip_h = facing < 0
		var left := absf(velocity.x) / run_speed
		_show(StringName("skid_%s" % side), 2 if left < 0.35 else int(left < 1.35))
		return
	if melee.active:
		sprite.flip_h = facing < 0
		_show(StringName("%s_%s" % [melee.attack, side]), melee.frame)
		if melee.charging and melee.charge_share() > 0.0:
			# He trembles and flickers, faster once the charge is full.
			var beat := Time.get_ticks_msec() / (45 if melee.charge_share() >= 1.0 else 90)
			sprite.position.x = beat % 2
			sprite.modulate = Color(1.3, 1.15, 0.75) if beat % 2 == 0 else Color.WHITE
		return
	if travel.mode == Travel.Mode.SWIM and core != Core.WINDUP and core != Core.LAUNCH:
		sprite.flip_h = facing < 0
		_show(&"corefly", travel.swim_frame())
		return
	if crouching:
		sprite.flip_h = facing < 0
		_show(StringName("crouch_%s" % side), int(Time.get_ticks_msec() / 450) % 2)
		return
	if _drop > 0.0:
		sprite.flip_h = facing < 0
		_show(&"droproll", mini(int((1.0 - _drop / drop_time) * DROP_FRAMES), DROP_FRAMES - 1))
		return
	if core == Core.WINDUP or core == Core.LAUNCH or (core == Core.FREEFALL and _push_hold > 0.0):
		_animate_core()
		return
	if not is_on_floor() and core == Core.FREEFALL and _somersault > 0.0:
		# He keeps facing the way he launched until the spin ends.
		_show(&"somersault", mini(int((1.0 - _somersault / somersault_time) * SOMERSAULT_FRAMES), SOMERSAULT_FRAMES - 1))
		return
	sprite.flip_h = facing < 0
	if not is_on_floor() and _flip < 1.0:
		_show(&"somersault", mini(int(_flip * SOMERSAULT_FRAMES), SOMERSAULT_FRAMES - 1))
		return
	var travelling := velocity.x * facing > TRAVEL_SPEED
	if not is_on_floor():
		if travelling and velocity.y > PEAK_SPEED * 1.5:
			_show(&"fall", 0 if velocity.y < max_fall_speed * 0.45 else 1)
		else:
			_show(_air_animation, _air_frame())
	elif _land_time > 0.0 and travelling == (direction != 0.0):
		# Frame 5 lands, frame 6 recovers. Skipped if his input no longer fits.
		_show(&"runjump" if travelling else &"jump", 5 if _land_time > LAND_FRAME_TIME else 6)
	elif absf(velocity.x) > 12.0 and not is_on_wall():
		if sprite.animation == &"runjump":
			_stride = 7.0
		elif sprite.animation == &"idle":
			_stride = 0.0
		_show(&"dash" if core_speed.active and absf(velocity.x) > run_speed * 1.05 else &"run", int(_stride))
	elif _stowing and _putting_away > 0.0:
		_show(StringName("stow_%s" % side), mini(int(_putting_away / STOW_TIME * STOW_FRAMES), STOW_FRAMES - 1))
	else:
		sprite.speed_scale = 1.0
		if sprite.animation != &"idle" or not sprite.is_playing():
			sprite.play(&"idle")


func _animate_wall(side: String) -> bool:
	sprite.flip_h = facing < 0
	if wall.forced():
		_show(StringName("walljump_%s" % side), 0 if _air_time < 0.07 else 1)
		return true
	match wall.mode:
		wall.Mode.PUSH:
			if absf(velocity.x) > 12.0 and not is_on_wall():
				return false
			_show(StringName("wallpush_%s" % side), int(Time.get_ticks_msec() / 420) % 2)
		wall.Mode.CLING:
			_show(StringName("cling_%s" % side), 2 if wall.fast else int(Time.get_ticks_msec() / 380) % 2)
		wall.Mode.RUN:
			_wall_stride = fmod(_wall_stride + STRIDE_RATE * wall.run_speed_now() / wall.run_speed * 0.95 * get_physics_process_delta_time(), 8.0)
			_show(StringName("wallclimb_%s" % side), int(_wall_stride))
		wall.Mode.LEDGE:
			var frame: int = wall.climb_frame()
			_show(StringName("ledge_%s" % side), frame)
			sprite.position = (wall.climb_spot(frame) - global_position).round()
		_:
			return false
	return true


## Steps of 22.5 degrees between straight down and his hands, or straight up and his flight.
func _core_frame() -> int:
	return roundi(absf(Vector2.UP.angle_to(core_direction)) / AIM_STEP)


## He faces what he pushes, then turns to face the way he is thrown.
func _animate_core() -> void:
	var sideways := absf(core_direction.x) > 0.1
	if core_pushed_off and core == Core.LAUNCH and _core_timer <= core_launch_time - 0.04:
		sprite.flip_h = core_direction.x < 0.0 if sideways else facing < 0
		_show(&"corefly", _core_frame())
		return
	sprite.flip_h = core_direction.x > 0.0 if sideways else facing < 0
	if core == Core.WINDUP and _core_timer > core_windup * 0.6:
		_show(&"corejump", 0)
	else:
		_show(&"corepush", _core_frame())


func _air_frame() -> int:
	if core == Core.FREEFALL:
		return 4 if velocity.y < PEAK_SPEED * 2.0 else 5
	if velocity.y < -PEAK_SPEED:
		return 1 if _air_time < 0.08 else 2
	return 3 if velocity.y < PEAK_SPEED * 1.5 else 4


func _show(animation: StringName, frame: int) -> void:
	sprite.speed_scale = 1.0
	sprite.animation = animation
	sprite.pause()
	sprite.frame = frame
