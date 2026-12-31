extends SceneTree
## Plays the test room with simulated input.
## Run: godot --headless --path . --fixed-fps 60 -s tests/test_movement.gd

var room: Node2D
var player: CharacterBody2D
var failures := 0


func _initialize() -> void:
	room = load("res://scenes/test_room.tscn").instantiate()
	root.add_child(room)
	player = room.get_node("Player")
	_run()


func check(label: String, ok: bool, detail := "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func place(x: float, y := 0.0) -> void:
	for action in ["move_left", "move_right", "jump"]:
		Input.action_release(action)
	player.position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	await steps(20)


## Holds jump for `hold` frames and returns the height, animations and landing point.
func jump(hold: int) -> Dictionary:
	var start := player.position
	var top := start.y
	var seen := {}
	Input.action_press("jump")
	for i in 120:
		await physics_frame
		if i == hold:
			Input.action_release("jump")
		top = minf(top, player.position.y)
		if not player.is_on_floor():
			seen[player.sprite.animation] = true
		elif i > 5:
			break
	Input.action_release("jump")
	return {height = start.y - top, seen = seen.keys(), distance = player.position.x - start.x}


func _run() -> void:
	await steps(5)
	await place(80)
	check("idles on the floor", player.is_on_floor() and player.sprite.animation == &"idle")

	var full := await jump(60)
	check("standing jump clears 52", full.height > 54 and full.height < 75, "%.1f px" % full.height)
	check("uses the standing jump", full.seen == [&"jump"], str(full.seen))
	await place(80)
	var tap := await jump(2)
	check("a tap jumps lower", tap.height < full.height * 0.6, "%.1f px" % tap.height)

	await place(1350)
	Input.action_press("move_right")
	await steps(40)
	check("reaches full speed", is_equal_approx(player.velocity.x, player.run_speed), "%.0f" % player.velocity.x)
	check("plays the run", player.sprite.animation == &"run")
	var leap := await jump(60)
	check("uses the running jump", leap.seen == [&"runjump"], str(leap.seen))
	check("running jump clears 112", leap.distance > 118, "%.0f px far, %.1f px high" % [leap.distance, leap.height])
	Input.action_release("move_right")
	await steps(30)
	check("stops and idles", player.velocity.x == 0.0 and player.sprite.animation == &"idle")

	# Take each gap from its near edge at full speed.
	for gap in [[420, 468], [588, 668], [798, 910]]:
		await place(gap[0] - 100 if gap[0] != 420 else 402)
		if gap[0] == 420:
			player.velocity.x = player.run_speed
		Input.action_press("move_right")
		while player.position.x < gap[0] - 6:
			await physics_frame
		await jump(60)
		check("crosses the gap at %d" % gap[0], player.is_on_floor() and player.position.x > gap[1] - 6 and player.position.y < 1.0, str(player.position))

	# Jumping just after leaving a ledge still works.
	await place(700)
	Input.action_press("move_right")
	while player.is_on_floor():
		await physics_frame
	await steps(2)
	Input.action_press("jump")
	await steps(3)
	check("late jump off a ledge works", player.velocity.y < 0.0)

	# Climb the ledges.
	await place(1070)
	for ledge in [[1030, -44], [1110, -88], [1030, -132], [1110, -176]]:
		Input.action_press("jump")
		await steps(2)
		for i in 90:
			var gap_x: float = ledge[0] - player.position.x
			Input.action_release("move_left")
			Input.action_release("move_right")
			if absf(gap_x) > 4.0:
				Input.action_press("move_right" if gap_x > 0.0 else "move_left")
			await physics_frame
			if player.is_on_floor():
				break
		Input.action_release("jump")
		Input.action_release("move_left")
		Input.action_release("move_right")
		await steps(12)
		check("reaches the ledge at %d" % ledge[1], absf(player.position.y - ledge[1]) < 1.0, str(player.position))

	await place(630)
	await steps(90)
	check("comes back after a fall", player.is_on_floor() and player.position.y < 1.0, str(player.position))

	print("%d failed" % failures)
	quit(1 if failures else 0)
