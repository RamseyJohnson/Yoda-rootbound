extends Node2D
## A plain room for tuning movement.

const FALL_LIMIT := 260.0

@onready var player: CharacterBody2D = $Player
@onready var emitter: Node2D = $ShotEmitter
@onready var readout: Label = $HUD/Readout
@onready var _spawn := player.position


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
	var core_name: String = ["ready", "windup", "launch", "freefall"][player.core]
	if player.core != player.Core.READY and player.core_pushed_off:
		core_name += " (push-off)"
	readout.text = "%s    core %s    dodge %s    hits %d    dodged %d" % [
		player.sprite.animation, core_name, "ready" if player.dodge_ready else "used", emitter.hits, emitter.dodges
	]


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
