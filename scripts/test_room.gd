extends Node2D
## A plain room for tuning movement.

const FALL_LIMIT := 260.0

@export var camera_left := -40
@export var camera_right := 2950
@export var camera_bottom := 120
## The room that T on the keyboard, or Menu on the controller, goes to.
## He comes back where he last stood if he falls, instead of at a named block.
@export var back_to_last_floor := false
@export_file("*.tscn") var other_room := ""

@onready var player: CharacterBody2D = $Player
@onready var emitter: Node2D = $ShotEmitter
@onready var readout: Label = $HUD/Readout
@onready var _spawn := player.position
## The last kind of energy handed to him, for trying things out.
var _pick := -1
var _last_floor := Vector2.ZERO


func _ready() -> void:
	var camera: Camera2D = player.get_node("Camera")
	camera.limit_left = camera_left
	camera.limit_right = camera_right
	camera.limit_bottom = camera_bottom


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
		for thing in $Pushables.get_children() + $Blocks.get_children() + ($Props.get_children() if has_node("Props") else []):
			if not thing.has_method(&"reset"):
				continue
			thing.reset()
	elif player.position.y > FALL_LIMIT and not player.dead:
		respawn(_last_floor if back_to_last_floor else _last_safe_spot())
	var core_name: String = ["ready", "windup", "launch", "freefall"][player.core]
	if player.core != player.Core.READY and player.core_pushed_off:
		core_name += " (push-off)"
	if player.is_on_floor() and player.velocity.y >= 0.0:
		_last_floor = player.position - Vector2(player.facing * 14.0, 0)
	readout.text = "%s    core %s    dodge %s    hits %d    dodged %d    absorbed %d    core level %d" % [
		player.sprite.animation, core_name, "ready" if player.dodge_ready else "used", emitter.hits, emitter.dodges, player.power.absorbed, player.power.core_level
	]


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	if other_room and ((key and key.pressed and not key.echo and key.physical_keycode == KEY_T) or (button and button.pressed and button.button_index == JOY_BUTTON_START)):
		get_tree().change_scene_to_file(other_room)
	# The shoulder buttons, Q and E, or the number keys hand him energy to try out.
	if button and button.pressed and button.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		hand_over(_pick + (1 if button.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1))
	elif key and key.pressed and not key.echo:
		if key.physical_keycode == KEY_E:
			hand_over(_pick + 1)
		elif key.physical_keycode == KEY_Q:
			hand_over(_pick - 1)
		elif key.physical_keycode >= KEY_0 and key.physical_keycode <= KEY_9:
			hand_over(posmod(key.physical_keycode - KEY_1, 10))
	# L, or pressing the right stick, tries out the higher core levels that upgrades will give.
	if (key and key.pressed and not key.echo and key.physical_keycode == KEY_L) or (button and button.pressed and button.button_index == JOY_BUTTON_RIGHT_STICK):
		player.power.core_level = player.power.core_level % 3 + 1


## Fills him up with one kind of energy.
func hand_over(pick: int) -> void:
	_pick = posmod(pick, Elements.ALL.size())
	player.stored.clear()
	player.stored.add(Elements.ALL[_pick], player.stored.limit)
	HitNumber.say(player, String(Elements.ALL[_pick]), Elements.ICONS[Elements.ALL[_pick]])


func respawn(spot: Vector2) -> void:
	player.wall.let_go()
	player.power.cancel()
	player.travel.let_go()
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
