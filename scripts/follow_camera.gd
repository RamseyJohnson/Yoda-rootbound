extends Camera2D
## Stays level during small jumps, keeps up with big launches and falls,
## and settles at his new height when he lands.

## How far above his feet the view is centred when he is standing.
@export var rest_height := 40.0
## He can rise this far before the camera starts to follow.
@export var rise_slack := 46.0
## The furthest he can get above his resting place on screen.
@export var rise_limit := 58.0
## The furthest he can get below it when he falls.
@export var fall_limit := 6.0
## How far the view shifts ahead of him at full speed.
@export var look_ahead := 28.0
@export var look_ahead_speed := 70.0
@export var side_rate := 12.0
@export var landing_rate := 6.0
@export var air_rate := 10.0

var _focus := Vector2.ZERO
var _look := 0.0
var _shake := 0.0

@onready var player: CharacterBody2D = get_parent()


func _ready() -> void:
	snap()


## Jumps straight to him, for respawns.
func snap() -> void:
	_look = 0.0
	_focus = player.global_position - Vector2(0.0, rest_height)
	_apply()


func _physics_process(delta: float) -> void:
	var feet := player.global_position
	var share := clampf(player.velocity.x / player.run_speed, -1.7, 1.7)
	_look = move_toward(_look, share * look_ahead, look_ahead_speed * delta)
	_focus.x = lerpf(_focus.x, feet.x + _look, 1.0 - exp(-side_rate * delta))

	var rest := feet.y - rest_height
	if player.is_on_floor():
		_focus.y = lerpf(_focus.y, rest, 1.0 - exp(-landing_rate * delta))
	else:
		var goal := clampf(_focus.y, rest, rest + rise_slack)
		_focus.y = lerpf(_focus.y, goal, 1.0 - exp(-air_rate * delta))
	_focus.y = clampf(_focus.y, rest - fall_limit, rest + rise_limit)
	_shake = move_toward(_shake, 0.0, 18.0 * delta)
	_apply()


## Jolts the view by up to this many pixels.
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _apply() -> void:
	global_position = (_focus + Vector2(0.0, _shake * (1.0 if Engine.get_physics_frames() / 2 % 2 else -1.0))).round()
