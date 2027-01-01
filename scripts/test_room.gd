extends Node2D
## A plain room for tuning movement.

const FALL_LIMIT := 260.0

@onready var player: CharacterBody2D = $Player
@onready var emitter: Node2D = $ShotEmitter
@onready var readout: Label = $HUD/Readout
@onready var _spawn := player.position
@onready var _hands: bool = player.wall.hands_on_wall


func _ready() -> void:
	var camera: Camera2D = player.get_node("Camera")
	camera.limit_left = -40
	camera.limit_right = 2950
	camera.limit_bottom = 120


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"restart"):
		respawn(_spawn)
		player.core_speed.refill()
		for thing in $Pushables.get_children():
			if not thing.has_method(&"reset"):
				continue
			thing.reset()
	elif player.position.y > FALL_LIMIT:
		respawn(_last_safe_spot())
	player.wall.hands_on_wall = _hands
	var core_name: String = ["ready", "windup", "launch", "freefall"][player.core]
	if player.core != player.Core.READY and player.core_pushed_off:
		core_name += " (push-off)"
	readout.text = "%s    core %s    dodge %s    hits %d    dodged %d    wall run %s" % [
		player.sprite.animation, core_name, "ready" if player.dodge_ready else "used", emitter.hits, emitter.dodges, "1 (hands)" if _hands else "2 (running)"
	]


## T on the keyboard or Y on the controller swaps between the two wall runs, for comparing them.
func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	if (key and key.pressed and not key.echo and key.physical_keycode == KEY_T) or (button and button.pressed and button.button_index == JOY_BUTTON_Y):
		_hands = not _hands


func respawn(spot: Vector2) -> void:
	player.wall.let_go()
	player.position = spot
	player.velocity = Vector2.ZERO
	player.core = player.Core.READY
	player.reset_physics_interpolation()
	player.get_node("Camera").snap()


## The start of the floor section to the left of the pit he fell into.
func _last_safe_spot() -> Vector2:
	var best := _spawn
	for section: StringName in [&"Gap48", &"Gap60", &"GapCore", &"Runway"]:
		var block: Node2D = $Blocks.get_node(NodePath(section))
		if block.position.x < player.position.x:
			best = block.position + Vector2(20, 0)
	return best
