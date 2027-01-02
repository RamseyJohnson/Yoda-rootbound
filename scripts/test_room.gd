extends Node2D
## A plain room for tuning movement.

const FALL_LIMIT := 260.0

@export var camera_left := -40
@export var camera_right := 2950
## The room that T on the keyboard, or Menu on the controller, goes to.
@export_file("*.tscn") var other_room := ""

@onready var player: CharacterBody2D = $Player
@onready var emitter: Node2D = $ShotEmitter
@onready var readout: Label = $HUD/Readout
@onready var _spawn := player.position


func _ready() -> void:
	var camera: Camera2D = player.get_node("Camera")
	camera.limit_left = camera_left
	camera.limit_right = camera_right
	camera.limit_bottom = 120


func _physics_process(_delta: float) -> void:
	if player.dead and player.dead_for > 2.0:
		respawn(_spawn)
		player.revive()
	if Input.is_action_just_pressed(&"restart"):
		respawn(_spawn)
		player.revive()
		player.gimer.refill()
		player.core_speed.refill()
		player.energy.refill()
		for thing in $Pushables.get_children():
			if not thing.has_method(&"reset"):
				continue
			thing.reset()
	elif player.position.y > FALL_LIMIT and not player.dead:
		respawn(_last_safe_spot())
	var core_name: String = ["ready", "windup", "launch", "freefall"][player.core]
	if player.core != player.Core.READY and player.core_pushed_off:
		core_name += " (push-off)"
	readout.text = "%s    core %s    dodge %s    hits %d    dodged %d    absorbed %d    core level %d    second jump: %s" % [
		player.sprite.animation, core_name, "ready" if player.dodge_ready else "used", emitter.hits, emitter.dodges, player.power.absorbed, player.power.core_level, ["regular", "somersault"][player.second_jump_look]
	]


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	if other_room and ((key and key.pressed and not key.echo and key.physical_keycode == KEY_T) or (button and button.pressed and button.button_index == JOY_BUTTON_START)):
		get_tree().change_scene_to_file(other_room)
	# J, or pressing the left stick, swaps the look of the second jump.
	if (key and key.pressed and not key.echo and key.physical_keycode == KEY_J) or (button and button.pressed and button.button_index == JOY_BUTTON_LEFT_STICK):
		player.second_jump_look = 1 - player.second_jump_look
	# L, or pressing the right stick, tries out the higher core levels that upgrades will give.
	if (key and key.pressed and not key.echo and key.physical_keycode == KEY_L) or (button and button.pressed and button.button_index == JOY_BUTTON_RIGHT_STICK):
		player.power.core_level = player.power.core_level % 3 + 1


func respawn(spot: Vector2) -> void:
	player.wall.let_go()
	player.power.cancel()
	player.gimer.cancel()
	player.position = spot
	player.velocity = Vector2.ZERO
	player.core = player.Core.READY
	player.reset_physics_interpolation()
	player.get_node("Camera").snap()


## The start of the floor section to the left of the pit he fell into.
func _last_safe_spot() -> Vector2:
	var best := _spawn
	for section: StringName in [&"Gap48", &"Gap60", &"GapCore", &"Runway"]:
		var block: Node2D = $Blocks.get_node_or_null(NodePath(section))
		if block and block.position.x < player.position.x:
			best = block.position + Vector2(20, 0)
	return best
