extends SceneTree
## Plays the wall moves with simulated input, then mashes buttons against one wall to look for an endless climb.
## Run: godot --headless --path . --fixed-fps 60 -s tests/test_wall.gd

const ACTIONS := ["move_left", "move_right", "aim_up", "aim_down", "jump", "core", "attack", "core_speed"]
const SHAFT_LEFT := 2850.0
const SHAFT_RIGHT := 2910.0
## Standing against the left face of the single wall.
const LONE := 2824.0

var room: Node2D
var player: CharacterBody2D
var wall: Node
var failures := 0


func _initialize() -> void:
	room = load("res://scenes/test_room.tscn").instantiate()
	root.add_child(room)
	player = room.get_node("Player")
	wall = player.get_node("WallMoves")
	_run()


func check(label: String, ok: bool, detail := "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func stick(direction: Vector2) -> void:
	for pair in [["move_left", -direction.x], ["move_right", direction.x], ["aim_up", -direction.y], ["aim_down", direction.y]]:
		if pair[1] > 0.01:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func tap(action: String, hold := 2) -> void:
	Input.action_press(action)
	await steps(hold)
	Input.action_release(action)


## On the floor at x, rested, or held in the air at y.
func place(x: float, y := 0.0) -> void:
	for action in ACTIONS:
		Input.action_release(action)
	player.melee.cancel()
	player.position = Vector2(x, 0)
	player.velocity = Vector2.ZERO
	player.wall.let_go()
	player.revive()
	player._safe = 0.0
	await steps(45)
	player.position = Vector2(x, 0)
	player.velocity = Vector2.ZERO
	await steps(3)
	player.core_speed.refill()
	if y != 0.0:
		player.position = Vector2(x, y)
		player.velocity = Vector2.ZERO


func land() -> void:
	for i in 400:
		if player.is_on_floor():
			return
		await physics_frame


func _run() -> void:
	await steps(5)
	# Push.
	await place(2600)
	stick(Vector2.RIGHT)
	await steps(30)
	check("holding into a wall pushes it", wall.mode == wall.Mode.PUSH and player.sprite.animation == &"wallpush_near", str(player.sprite.animation))
	await place(190)
	stick(Vector2.RIGHT)
	await steps(30)
	check("a low step is not a wall", wall.mode == wall.Mode.NONE)

	# Cling.
	for case in [["straight in", Vector2.RIGHT, 20.0, 40.0], ["down and in", Vector2(1, 1).normalized(), 110.0, 150.0]]:
		await place(LONE, -300)
		stick(case[1])
		await steps(40)
		check("%s clings and slides" % case[0], wall.mode == wall.Mode.CLING and player.velocity.y > case[2] and player.velocity.y < case[3], "%.0f a second" % player.velocity.y)
	await place(LONE, -300)
	await steps(40)
	check("no direction, no cling", wall.mode == wall.Mode.NONE and player.velocity.y > 300.0)

	# Wall run.
	var heights: Array[float] = []
	for boosted in [false, true]:
		await place(LONE, -70)
		stick(Vector2(1, -1).normalized())
		if boosted:
			Input.action_press("core_speed")
		var ran := 0
		var top := 0.0
		for i in 160:
			await physics_frame
			ran += int(wall.mode == wall.Mode.RUN)
			top = minf(top, player.position.y + 70.0)
		heights.append(-top)
		check("wall run lasts about half a second%s" % (" at core speed" if boosted else ""), absi(ran - 30) < 5, "%.2f seconds, %.0f px up" % [ran / 60.0, -top])
		check("  then he clings", wall.mode == wall.Mode.CLING)
	check("core speed takes him further", heights[1] > heights[0] + 30.0)
	await place(2605)
	stick(Vector2(1, -1).normalized())
	await tap("jump", 4)
	for i in 140:
		await physics_frame
		if player.is_on_floor() and player.position.y < -100.0:
			break
	stick(Vector2.ZERO)
	await steps(20)
	check("he runs up and over a 130 wall", player.position.y == -130.0 or absf(player.position.y + 130.0) < 1.0, str(player.position))

	# He needs to be going up, or nearly level, to start a wall run.
	for case in [[-100.0, true], [0.0, true], [120.0, false], [300.0, false]]:
		await place(LONE, -300)
		player.velocity.y = case[0]
		stick(Vector2(1, -1).normalized())
		await steps(4)
		check("moving %.0f: %s" % [case[0], "runs up" if case[1] else "clings instead"], wall.mode == (wall.Mode.RUN if case[1] else wall.Mode.CLING))
	await steps(60)
	check("  and a cling never turns into a run", wall.mode == wall.Mode.CLING and player.velocity.y > 0.0)

	# Ledges.
	for reach in [["jumping at a 48 step", 0.0], ["falling past it", -46.0]]:
		await place(2702, reach[1])
		stick(Vector2.LEFT)
		if reach[1] == 0.0:
			await tap("jump", 12)
		var grabbed := false
		for i in 60:
			await physics_frame
			grabbed = grabbed or wall.mode == wall.Mode.LEDGE
			if grabbed and wall.mode == wall.Mode.NONE and player.is_on_floor():
				break
		check("%s, he pulls himself up" % reach[0], grabbed and absf(player.position.y + 48.0) < 1.0, str(player.position))
	await place(2702, -60)
	stick(Vector2(-1, 1).normalized())
	var took := false
	for i in 40:
		await physics_frame
		took = took or wall.mode == wall.Mode.LEDGE
	check("holding down, he lets the ledge go by", not took)

	# Wall jump.
	await place(LONE, -300)
	stick(Vector2.RIGHT)
	await steps(20)
	player.dodge_ready = false
	player.melee.air_ready = false
	player.core = player.Core.FREEFALL
	var from := player.position
	await tap("jump")
	await steps(5)
	check("jump kicks him away, whatever he holds", player.velocity.x < -150.0 and player.velocity.y < 0.0 and player.facing == -1, str(player.velocity))
	check("it gives back dodge, attack and core push", player.dodge_ready and player.melee.air_ready and player.core == player.Core.READY)
	await steps(20)
	check("then he can steer", player.velocity.x > -150.0, "%.0f" % player.velocity.x)
	var furthest := from.x - player.position.x
	check("  after being carried clear", furthest > 30.0, "%.0f px" % furthest)
	for i in 120:
		await physics_frame
		if wall.on_wall():
			break
	var back_at := player.position.y
	check("holding back, he returns to the wall lower down", wall.on_wall() and back_at > from.y + 5.0, "%.0f px lower" % (back_at - from.y))
	player.dodge_ready = false
	var second_from := player.position.y
	await tap("jump")
	await steps(5)
	check("he can kick off the same wall again", player.velocity.x < -150.0 and player.velocity.y < -150.0, str(player.velocity))
	check("  but it gives nothing back", not player.dodge_ready)
	await steps(6)
	check("  and it rises as high as the first when he is lower down", second_from - player.position.y > 25.0, "%.0f px" % (second_from - player.position.y))

	# One run up each wall until he lands or uses another.
	await place(LONE, -100)
	stick(Vector2(1, -1).normalized())
	await steps(15)
	check("he starts up the wall", wall.mode == wall.Mode.RUN)
	await tap("jump")
	await steps(12)
	player.position = Vector2(LONE, player.position.y)
	player.velocity = Vector2(0, -150)
	var ran_again := false
	for i in 30:
		await physics_frame
		ran_again = ran_again or wall.mode == wall.Mode.RUN
	check("after kicking off it he can't run up it again", not ran_again)

	# Attacking from the wall.
	await place(LONE, -300)
	stick(Vector2.RIGHT)
	await steps(20)
	await tap("attack")
	check("X on a wall swings away from it", player.melee.attack == &"air_f" and player.facing == -1)
	await place(LONE, -300)
	stick(Vector2.RIGHT)
	await steps(20)
	await tap("core", 3)
	await steps(6)
	check("the core push works from a wall", player.core_pushed_off and player.velocity.x < -300.0, "%.0f" % player.velocity.x)

	# Back and forth up the shaft.
	await place(SHAFT_RIGHT - 6.0)
	var toward := 1.0
	stick(Vector2(toward, 0))
	await tap("jump", 12)
	var jumps := 0
	var highest := 0.0
	for i in 900:
		await physics_frame
		if wall.on_wall() and player.velocity.y > -40.0:
			toward = -wall.side
			Input.action_press("jump")
			await physics_frame
			Input.action_release("jump")
			stick(Vector2(toward, 0))
			jumps += 1
		highest = minf(highest, player.position.y)
		if player.position.y < -400.0:
			break
	check("two walls can be climbed by jumping between them", player.position.y < -400.0, "%d jumps, %.0f px up" % [jumps, -highest])

	await _mash()
	print("%d failed" % failures)
	quit(1 if failures else 0)


## Random play against one wall that never touches the floor. If any mix of moves climbs for ever, this should find it.
func _mash() -> void:
	# A wall with no top, far from everything.
	var tall: StaticBody2D = load("res://scripts/block.gd").new()
	tall.size = Vector2(20, 12000)
	tall.position = Vector2(6000, -9000)
	room.add_child(tall)
	room.set_physics_process(false)
	var random := RandomNumberGenerator.new()
	var worst := 0.0
	var ways := [Vector2(1, 0), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(-1, -1), Vector2.ZERO]
	for attempt in 120:
		random.seed = attempt
		for action in ACTIONS:
			Input.action_release(action)
		player.melee.cancel()
		player.core = player.Core.READY
		player.dodge_ready = true
		player.core_speed.refill()
		wall.tick(true, false, 0.0)
		player.position = Vector2(5994, 0)
		player.velocity = Vector2.ZERO
		# Mostly hold towards the wall, which is how anyone would try to climb it.
		var eager := random.randf_range(0.4, 0.95)
		var top := 0.0
		for i in 600:
			if i % random.randi_range(3, 14) == 0:
				stick((ways[random.randi_range(0, 2)] if random.randf() < eager else ways[random.randi_range(0, 7)] as Vector2).normalized())
			for action in ["jump", "core", "attack"]:
				if random.randf() < 0.12:
					Input.action_press(action)
				elif random.randf() < 0.4:
					Input.action_release(action)
			if random.randf() < 0.05:
				Input.action_press("core_speed")
			await physics_frame
			top = minf(top, player.position.y)
			if player.position.x < 5600.0 or player.position.y > 2500.0:
				break
		worst = maxf(worst, -top)
	# One trick at a time, kicking off the same wall again and again for 15 seconds.
	var climber: GDScript = load("res://tests/same_wall_player.gd")
	for way: String in climber.WAYS:
		for action in ACTIONS:
			Input.action_release(action)
		# Let any press from before run out.
		await steps(12)
		player.melee.cancel()
		player.core = player.Core.READY
		player.core_speed.refill()
		wall.let_go()
		wall.tick(true, false, 0.0)
		player.position = Vector2(5994, 0)
		player.velocity = Vector2.ZERO
		var tries: RefCounted = climber.new(player, way)
		var peak := 0.0
		var late_peak := 0.0
		for i in 900:
			tries.step(1.0 / 60.0)
			await physics_frame
			peak = minf(peak, player.position.y)
			# By the fifth kick every move has been used up, so he should be sinking for good.
			if tries.kicks.size() > 4:
				late_peak = minf(late_peak, player.position.y) if late_peak != 0.0 else player.position.y
		check("same wall, %s" % climber.WAYS[way].to_lower(), tries.kicks.size() > 4 and late_peak > 0.0, "%d kicks, best %.0f px up, from the fifth kick at least %.0f px below the start" % [tries.kicks.size(), -peak, late_peak])
	# The cleverest climb there is: run up, kick off, push upwards, come back, and try it all again.
	for action in ACTIONS:
		Input.action_release(action)
	player.melee.cancel()
	player.core_speed.refill()
	wall.tick(true, false, 0.0)
	player.position = Vector2(5994, 0)
	player.velocity = Vector2.ZERO
	var best := 0.0
	var best_late := 0.0
	for i in 1800:
		var up_and_in := Vector2(1, -1).normalized()
		Input.action_press("core_speed")
		if wall.mode == wall.Mode.CLING and wall.run_left <= 0.0:
			stick(Vector2.RIGHT)
			await tap("jump")
		elif not wall.on_wall() and not wall.forced() and player.velocity.y > -20.0 and player.core == player.Core.READY:
			stick(Vector2.DOWN)
			await tap("core")
		else:
			stick(up_and_in)
		await physics_frame
		best = minf(best, player.position.y)
		if i > 300:
			best_late = minf(best_late, player.position.y)
	check("the cleverest climb tops out too", -best < 480.0 and best_late > best, "%.0f px, never beaten later" % -best)
	check("no endless climb up one wall in 120 random tries", worst < 480.0, "highest was %.0f px" % worst)
	room.set_physics_process(true)
