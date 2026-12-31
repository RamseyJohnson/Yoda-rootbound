extends CharacterBody2D
## Running, a standing jump and a running jump. Tune the values in the Inspector.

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
@export var standing_jump_height := 62.0
@export var running_jump_height := 54.0
@export var time_to_peak := 0.36
## Above 1, he falls faster than he rises.
@export var fall_multiplier := 1.35
## Below 1, he hangs briefly at the top of a held jump.
@export var peak_multiplier := 0.6
## Upward speed that is kept when jump is released early.
@export_range(0.0, 1.0) var release_cut := 0.45
@export var max_fall_speed := 380.0
## Extra forward speed at the start of a running jump.
@export var running_jump_boost := 20.0
## At or above this share of run_speed, a jump becomes a running jump.
@export_range(0.0, 1.0) var running_jump_threshold := 0.6

@export_group("Forgiveness")
## Time after leaving a ledge when he can still jump.
@export var coyote_time := 0.09
## Time before landing when a jump press still counts.
@export var jump_buffer := 0.1

const PEAK_SPEED := 45.0
const LAND_FRAME_TIME := 0.06

var facing := 1
var _coyote := 0.0
var _buffer := 0.0
var _rising_jump := false
var _air_animation := &"jump"
var _air_time := 0.0
var _land_time := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite


func _physics_process(delta: float) -> void:
	var direction := signf(Input.get_axis(&"move_left", &"move_right"))
	var was_on_floor := is_on_floor()

	_coyote = coyote_time if was_on_floor else maxf(_coyote - delta, 0.0)
	_buffer = jump_buffer if Input.is_action_just_pressed(&"jump") else maxf(_buffer - delta, 0.0)

	_move(direction, was_on_floor, delta)
	if not was_on_floor:
		_fall(delta)
	if _buffer > 0.0 and _coyote > 0.0:
		_jump(direction)
	if _rising_jump and velocity.y < 0.0 and not Input.is_action_pressed(&"jump"):
		velocity.y *= release_cut
		_rising_jump = false

	move_and_slide()

	if is_on_floor():
		if not was_on_floor:
			_land_time = LAND_FRAME_TIME * 2.0
			_rising_jump = false
		_air_time = 0.0
	else:
		if was_on_floor and velocity.y >= 0.0:
			# He walked off a ledge.
			_air_animation = _jump_type(direction)
		_air_time += delta
	_land_time = maxf(_land_time - delta, 0.0)
	_animate(direction)


func _move(direction: float, on_floor: bool, delta: float) -> void:
	if direction != 0.0:
		facing = int(direction)
	var rate := air_acceleration
	if on_floor:
		if direction == 0.0:
			rate = friction
		elif velocity.x * direction < 0.0:
			rate = turn_acceleration
		else:
			rate = acceleration
	# Keep the running jump boost while he holds forward in the air.
	if not on_floor and velocity.x * direction > run_speed:
		return
	velocity.x = move_toward(velocity.x, direction * run_speed, rate * delta)


func _gravity() -> float:
	return 2.0 * standing_jump_height / (time_to_peak * time_to_peak)


func _fall(delta: float) -> void:
	var multiplier := 1.0
	if absf(velocity.y) < PEAK_SPEED and Input.is_action_pressed(&"jump"):
		multiplier = peak_multiplier
	elif velocity.y > 0.0:
		multiplier = fall_multiplier
	velocity.y = minf(velocity.y + _gravity() * multiplier * delta, max_fall_speed)


func _jump_type(direction: float) -> StringName:
	var fast := velocity.x * direction >= run_speed * running_jump_threshold
	return &"runjump" if direction != 0.0 and fast else &"jump"


func _jump(direction: float) -> void:
	_air_animation = _jump_type(direction)
	var height := standing_jump_height
	if _air_animation == &"runjump":
		height = running_jump_height
		velocity.x += direction * running_jump_boost
	velocity.y = -sqrt(2.0 * _gravity() * height)
	_rising_jump = true
	_air_time = 0.0
	_buffer = 0.0
	_coyote = 0.0


func _animate(direction: float) -> void:
	sprite.flip_h = facing < 0
	if not is_on_floor():
		_show(_air_animation, _air_frame())
	elif _land_time > 0.0 and (_air_animation == &"runjump") == (direction != 0.0):
		# Frame 5 lands, frame 6 recovers. Skipped if his input no longer fits.
		_show(_air_animation, 5 if _land_time > LAND_FRAME_TIME else 6)
	elif absf(velocity.x) > 12.0 and not is_on_wall():
		if sprite.animation != &"run" or not sprite.is_playing():
			var from_leap := sprite.animation == &"runjump"
			sprite.play(&"run")
			sprite.frame = 7 if from_leap else 0
		sprite.speed_scale = clampf(absf(velocity.x) / run_speed, 0.45, 1.2)
	else:
		sprite.speed_scale = 1.0
		if sprite.animation != &"idle" or not sprite.is_playing():
			sprite.play(&"idle")


func _air_frame() -> int:
	if velocity.y < -PEAK_SPEED:
		return 1 if _air_time < 0.08 else 2
	return 3 if velocity.y < PEAK_SPEED * 1.5 else 4


func _show(animation: StringName, frame: int) -> void:
	sprite.speed_scale = 1.0
	sprite.animation = animation
	sprite.pause()
	sprite.frame = frame
