extends RefCounted
## A simulated player who kicks off a wall to his right, then tries to get back to it with one trick, over and over.
## Used by test_wall.gd, and for recording the attempts.

const WAYS := {
	"steer": "Steer back",
	"dodge": "Air dodge back",
	"core": "Core push back",
	"core_up": "Core push up and back",
	"attack": "Attack to float, then steer",
	"all": "Dodge, core push and attack together",
	"speed": "Core speed and wall run",
}

var player: CharacterBody2D
var way := ""
## Every time he has kicked off, and how high he was.
var kicks: Array[float] = []

var _air := 0.0
var _hold := 0
## He saves the trick until he has kicked off.
var _tried := true


func _init(who: CharacterBody2D, which: String) -> void:
	player = who
	way = which


func aim(x: float, y: float) -> void:
	for pair in [["move_left", -x], ["move_right", x], ["aim_up", -y], ["aim_down", y]]:
		if pair[1] > 0.01:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func step(delta: float) -> void:
	var wall: Node = player.wall
	for action in ["jump", "core", "attack"]:
		Input.action_release(action)
	if way == "speed":
		Input.action_press("core_speed")
	if wall.on_wall():
		aim(1.0, -1.0 if way == "speed" else 0.0)
		if wall.mode == wall.Mode.CLING and player.velocity.y >= 0.0:
			_air += delta
			if _air > 0.15:
				Input.action_press("jump")
				kicks.append(player.position.y)
				_air = 0.0
				_tried = false
		return
	if wall.forced():
		_air = 0.0
		return
	_air += delta
	if _hold > 0:
		# Keep the stick still until the core push has read it.
		_hold -= 1
		return
	aim(1.0, -1.0 if way == "speed" else 0.0)
	if way == "all" and _tried and player.velocity.y > 0.0 and player._dodge <= 0.0:
		if player.core == player.Core.READY:
			_push(-0.7, 0.7)
		elif player.core == player.Core.FREEFALL and player.melee.air_ready:
			Input.action_press("attack")
	if _tried:
		return
	match way:
		"dodge", "all":
			_tried = true
			Input.action_press("jump")
		"core":
			_tried = true
			_push(-1.0, 0.0)
		"core_up":
			_tried = true
			_push(-0.7, 0.7)
		"attack":
			_tried = true
			Input.action_press("attack")


## Pushes his hands that way, which throws him the other way.
func _push(x: float, y: float) -> void:
	aim(x, y)
	_hold = 4
	Input.action_press("core")
