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
	for action in ["move_left", "move_right", "aim_up", "aim_down", "jump", "core", "core_speed"]:
		Input.action_release(action)
	player.position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	player.wall.let_go()
	player.revive()
	player._safe = 0.0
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


## Jumps, waits, then core pushes with the given directions held.
func core_jump(aim: Array, wait := 12) -> void:
	Input.action_press("jump")
	await steps(wait)
	Input.action_release("jump")
	await steps(1)
	for action in aim:
		Input.action_press(action)
	Input.action_press("core")
	await steps(2)
	Input.action_release("core")


## Jumps, waits, then air dodges with the given directions held.
func air_dodge(aim: Array, wait := 10) -> void:
	Input.action_press("jump")
	await steps(wait)
	Input.action_release("jump")
	await steps(1)
	for action in aim:
		Input.action_press(action)
	Input.action_press("jump")
	await steps(2)
	Input.action_release("jump")


## Jumps, then core jumps once he has dropped close to the floor.
func core_near_floor(aim: Array) -> void:
	Input.action_press("jump")
	await steps(4)
	Input.action_release("jump")
	while player.velocity.y <= 0.0 or player.position.y < -14.0:
		await physics_frame
	for action in aim:
		Input.action_press(action)
	Input.action_press("core")
	await steps(2)
	Input.action_release("core")


## The highest point he reaches above `floor_y` before landing.
func peak(floor_y: float) -> float:
	var highest := 0.0
	for i in 240:
		await physics_frame
		highest = maxf(highest, floor_y - player.position.y)
		if player.is_on_floor():
			break
	return highest


func press_stick(stick: Vector2) -> void:
	for pair in [["move_left", -stick.x], ["move_right", stick.x], ["aim_up", -stick.y], ["aim_down", stick.y]]:
		if pair[1] > 0.0:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func release(aim: Array) -> void:
	for action in aim:
		Input.action_release(action)


func wait_for(state: int) -> void:
	for i in 60:
		if player.core == state:
			return
		await physics_frame


func land() -> void:
	for i in 240:
		if player.is_on_floor():
			return
		await physics_frame


func _run() -> void:
	await steps(5)
	await place(80)
	check("idles on the floor", player.is_on_floor() and player.sprite.animation == &"idle")

	var full := await jump(60)
	check("first jump is low", full.height > 25 and full.height < 34, "%.1f px" % full.height)
	check("uses the standing jump", full.seen == [&"jump"], str(full.seen))
	await place(80)
	var tap := await jump(2)
	check("a tap jumps lower", tap.height < full.height * 0.6, "%.1f px" % tap.height)

	await place(1350)
	Input.action_press("move_right")
	await steps(40)
	check("reaches full speed", is_equal_approx(player.velocity.x, player.run_speed), "%.0f" % player.velocity.x)
	var leap := await jump(60)
	check("uses the running jump", leap.seen == [&"runjump", &"fall"], str(leap.seen))
	check("running jump clears 60", leap.distance > 63, "%.0f px far, %.1f px high" % [leap.distance, leap.height])
	Input.action_release("move_right")
	await steps(30)
	check("stops and idles", player.velocity.x == 0.0 and player.sprite.animation == &"idle")

	# Core jump, straight up.
	await place(1500)
	await core_jump([])
	var from := player.position.y
	var top := from
	for i in 90:
		await physics_frame
		top = minf(top, player.position.y)
	check("open-air push gives a small lift", from - top > 25.0 and from - top < 55.0, "%.1f px on top of the first jump" % (from - top))
	check("goes straight up with no aim", absf(player.position.x - 1500) < 0.1)

	# Pushing off a surface.
	await place(1500)
	await core_jump([], 12)
	check("no push-off at the top of a jump", not player.core_pushed_off)
	var mid_air := await peak(0.0)
	await place(1500)
	await core_near_floor([])
	var flipped := false
	for i in 30:
		flipped = flipped or player.sprite.animation == &"somersault"
		await physics_frame
	check("somersaults after a push-off", flipped)
	await place(1500)
	await land()
	await steps(2)
	await core_near_floor([])
	check("pushes off the floor", player.core_pushed_off, "%.0f px up" % -player.position.y)
	var pushed := await peak(0.0)
	check("floor push-off beats a mid-air core jump", pushed > mid_air + 100.0, "%.0f px against %.0f px" % [pushed, mid_air])
	await place(1350)
	await core_near_floor([])
	await land()
	check("push-off reaches 160", absf(player.position.y + 160.0) < 1.0, str(player.position))
	await place(1350)
	await core_jump([], 12)
	await land()
	check("a mid-air core jump cannot", player.position.y > -1.0, str(player.position))
	for near_wall in [["move_left", true], ["move_right", false]]:
		await place(8, -200)
		player.position = Vector2(8, -200)
		player.velocity = Vector2.ZERO
		Input.action_press(near_wall[0])
		Input.action_press("core")
		await steps(2)
		check("%s beside the left wall: %s" % [near_wall[0], "pushes off" if near_wall[1] else "no push-off"], player.core != player.Core.READY and player.core_pushed_off == near_wall[1])
		await place(80)
		await land()
		await steps(2)
	check("nothing is left pressed", player.is_on_floor())

	# Direction is locked during the launch.
	await place(1500)
	await core_jump(["move_left", "aim_down"])
	release(["move_left", "aim_down"])
	Input.action_press("move_left")
	await wait_for(player.Core.LAUNCH)
	await steps(1)
	var locked := true
	while player.core == player.Core.LAUNCH:
		locked = locked and player.velocity.normalized().is_equal_approx(player.core_direction)
		await physics_frame
	check("pushing down and left throws him up and right", player.core_direction.x > 0.6 and player.core_direction.y < -0.6, str(player.core_direction))
	check("stick is ignored during the launch", locked and player.velocity.x > 0.0)
	check("then enters freefall", player.core == player.Core.FREEFALL)
	await steps(4)
	check("holds the push pose after an open-air push", player.sprite.animation == &"corepush" and player.sprite.flip_h)
	await steps(10)
	check("stick steers again in freefall", player.velocity.x < 0.0, "%.0f" % player.velocity.x)

	# One core jump until he lands.
	Input.action_release("move_left")
	check("is still in the air", not player.is_on_floor())
	Input.action_press("core")
	await steps(3)
	check("only one core jump per airtime", player.core == player.Core.FREEFALL)
	Input.action_release("core")
	await land()
	await steps(2)
	check("landing restores it", player.core == player.Core.READY)

	# All 16 directions.
	var right := 0
	for step in 16:
		var stick := Vector2.from_angle(step * TAU / 16.0 + 0.12)
		await place(1420)
		await steps(2)
		Input.action_press("jump")
		await steps(10)
		Input.action_release("jump")
		await steps(1)
		press_stick(stick)
		Input.action_press("core")
		await steps(2)
		Input.action_release("core")
		var expected := -Vector2.from_angle(step * TAU / 16.0)
		await wait_for(player.Core.LAUNCH)
		await steps(2)
		var flew := player.velocity.normalized().dot(expected) > 0.99
		if player.core_direction.is_equal_approx(expected) and flew:
			right += 1
		else:
			print("      step %d wanted %s got %s, velocity %s" % [step, expected, player.core_direction, player.velocity])
		press_stick(Vector2.ZERO)
		await land()
		await steps(8)
	check("pushes in 16 directions", right == 16, "%d right" % right)

	# The blast.
	var crate: RigidBody2D = room.get_node("Pushables/Crate2")
	var target: CharacterBody2D = room.get_node("Pushables/Target")
	var crate_from := crate.global_position.x
	await place(1695)
	await core_jump(["move_right", "aim_down"], 5)
	await steps(25)
	check("blast shoves a crate", crate.global_position.x > crate_from + 15.0, "%.0f px" % (crate.global_position.x - crate_from))
	await land()
	for toward in [true, false]:
		player.core = player.Core.READY
		player.position = target.global_position + Vector2(-45, 13)
		player.velocity = Vector2.ZERO
		target.pushes = 0
		press_stick(Vector2.RIGHT if toward else Vector2.LEFT)
		Input.action_press("core")
		await steps(8)
		Input.action_release("core")
		press_stick(Vector2.ZERO)
		check("blast hits a target in front" if toward else "blast ignores a target behind", target.pushes == (1 if toward else 0) and not player.core_pushed_off)
		await land()
		await steps(60)
	Input.action_press("restart")
	await steps(3)
	Input.action_release("restart")
	check("restart puts the crates back", absf(crate.global_position.x - crate_from) < 2.0)

	# Jumping just after leaving a ledge is still a first jump.
	await place(700)
	Input.action_press("move_right")
	while player.is_on_floor():
		await physics_frame
	await steps(2)
	Input.action_press("jump")
	await steps(3)
	check("late jump off a ledge keeps the core jump", player.velocity.y < 0.0 and player.core == player.Core.READY)

	# Widest gap.
	await place(690)
	Input.action_press("move_right")
	while player.position.x < 770:
		await physics_frame
	await core_jump(["move_left", "aim_down"], 3)
	Input.action_release("move_left")
	Input.action_press("move_right")
	await land()
	check("core jump crosses the 170 gap", player.position.x > 965 and player.position.y < 1.0, str(player.position))

	# Ledges.
	for ledge in [[1140, -110, 0.0], [1140, -230, -110.0]]:
		await place(ledge[0] + 35, ledge[2])
		await core_jump([], 3)
		await land()
		await steps(3)
		check("push-off reaches %d" % ledge[1], absf(player.position.y - ledge[1]) < 1.0, str(player.position))

	# Air dodge.
	for aim in [[["move_right"], 53], [["move_left"], -53], [["move_left", "aim_up"], -53], [["move_right", "aim_down"], 53], [["aim_up"], 14], [["aim_down"], 14], [[], 14]]:
		await place(1420)
		player.facing = 1
		await air_dodge(aim[0], 14)
		var begin := player.position
		var dodge_frames := 2
		var safe_frames := 2 if player.is_invulnerable() else 0
		while player._dodge > 0.0 and dodge_frames < 60:
			await physics_frame
			dodge_frames += 1
			if player.is_invulnerable():
				safe_frames += 1
		var travelled := player.position - begin
		var straight: bool = absf(travelled.x - aim[1]) < 4.0 and absf(travelled.y) < 1.0
		check("dodges %s" % [aim[0]], straight and safe_frames >= 12 and safe_frames <= dodge_frames, "moved %s, safe for %d of %d frames" % [travelled.round(), safe_frames, dodge_frames])
		release(aim[0])
		await land()

	await place(1420)
	await air_dodge([], 14)
	check("plays the air twist", player.sprite.animation == &"airtwist" and not player.dodge_ready)
	while player._dodge > 0.0:
		await physics_frame
	Input.action_press("jump")
	await steps(2)
	check("only one dodge per airtime", player._dodge == 0.0 and not player.is_on_floor())
	Input.action_release("jump")
	Input.action_press("core")
	await steps(2)
	check("can still core jump after a dodge", player.core != player.Core.READY)
	Input.action_release("core")
	await land()
	await steps(2)
	check("landing restores the dodge", player.dodge_ready)

	# Hits only count when he is not dodging.
	var emitter: Node2D = room.get_node("ShotEmitter")
	for dodging in [false, true]:
		await place(1600)
		emitter.hits = 0
		emitter.dodges = 0
		emitter.interval = 999.0
		emitter._timer = 999.0
		emitter._shots.clear()
		emitter._shots.append({x = 1600.0 - emitter.position.x + 40.0, passed = false, hit = false})
		if dodging:
			await air_dodge([], 12)
		else:
			await jump(20)
		await steps(40)
		check("dodge avoids a shot" if dodging else "shot hits without a dodge", emitter.hits == (0 if dodging else 1) and emitter.dodges == (1 if dodging else 0), "%d hits, %d dodges" % [emitter.hits, emitter.dodges])

	# Core speed.
	var boost: Node = player.core_speed
	await place(1310)
	boost.refill()
	Input.action_press("core_speed")
	await steps(20)
	check("core speed uses nothing while he stands still", boost.stamina == boost.max_stamina and not boost.active)
	Input.action_press("move_right")
	await steps(25)
	check("core speed is 60% faster", is_equal_approx(player.velocity.x, player.run_speed * 1.6), "%.0f against %.0f" % [player.velocity.x, player.run_speed])
	var sprint := await jump(60)
	check("it carries into a longer jump", sprint.distance > leap.distance + 20.0, "%.0f px against %.0f" % [sprint.distance, leap.distance])
	for i in 200:
		player.position.x = 1400.0
		await physics_frame
		if boost.exhausted:
			break
	check("it runs out", boost.exhausted and not boost.active and boost.stamina == 0.0)
	player.position.x = 1400.0
	await steps(20)
	check("then he slows to a normal run", is_equal_approx(player.velocity.x, player.run_speed), "%.0f" % player.velocity.x)
	Input.action_release("move_right")
	var wait := 0
	while boost.exhausted and wait < 400:
		await physics_frame
		wait += 1
	check("an empty bar needs a rest", wait > 50 and boost.share() >= 0.25, "%.1f seconds" % (wait / 60.0))
	while boost.stamina < boost.max_stamina and wait < 1000:
		await physics_frame
		wait += 1
	check("it refills slowly", wait > 240 and wait < 420, "%.1f seconds" % (wait / 60.0))
	Input.action_release("core_speed")

	# Skid.
	await place(1400)
	boost.refill()
	Input.action_press("core_speed")
	Input.action_press("move_right")
	await steps(30)
	check("sprinting has its own animation", player.sprite.animation == &"dash")
	check("it leaves a trail", player.specks.count() > 8)
	Input.action_release("move_right")
	Input.action_press("aim_down")
	await steps(2)
	var slid_from := player.position.x
	check("down at core speed starts a skid", player.skidding and player.sprite.animation == &"skid_near" and not boost.active)
	var slide := 0
	while player.skidding and slide < 120:
		await physics_frame
		slide += 1
	await steps(2)
	check("he skids to a halt, then crouches", player.crouching and absf(player.velocity.x) < 20.0, "%.0f px in %.2f seconds" % [player.position.x - slid_from, slide / 60.0])
	Input.action_release("aim_down")
	Input.action_release("core_speed")
	await steps(60)
	check("the trail fades away", player.specks.count() == 0)

	# Low gaps. From a standstill against one, no angle of the stick gets him in.
	for tilt: float in [1.0, 0.7, 0.5, 0.38, 0.3, 0.2]:
		await place(2215)
		Input.action_press("move_right")
		await steps(20)
		Input.action_press("move_right", tilt)
		Input.action_press("aim_down", sqrt(maxf(1.0 - tilt * tilt, 0.5)))
		await steps(40)
		check("no run-up, no skid (tilt %.2f)" % tilt, player.position.x < 2230.0 and not player.skidding, "%.0f" % player.position.x)
		Input.action_release("move_right")
		Input.action_release("aim_down")
	var body: RectangleShape2D = player.get_node("Collision").shape
	await place(2120)
	Input.action_press("move_right")
	await steps(90)
	check("he cannot run through a low gap", player.position.x < 2230.0, "%.0f" % player.position.x)
	Input.action_release("move_right")
	for gap in [["wall", 2060.0, 2200.0, 2254.0], ["tunnel", 2262.0, 2372.0, 2510.0]]:
		await place(gap[1])
		boost.refill()
		Input.action_press("core_speed")
		Input.action_press("move_right")
		while player.position.x < gap[2]:
			await physics_frame
		Input.action_press("aim_down")
		await steps(2)
		Input.action_release("aim_down")
		Input.action_release("move_right")
		Input.action_release("core_speed")
		var tallest := 0.0
		for i in 200:
			await physics_frame
			if player.cramped:
				tallest = maxf(tallest, body.size.y)
			if i == 10:
				Input.action_press("jump")
			elif i == 12:
				Input.action_release("jump")
			if not player.skidding:
				break
		await steps(10)
		check("he skids right through the low %s" % gap[0], player.position.x > gap[3] and tallest == 17.0 and body.size.y == 26.0 and player.is_on_floor(), "stopped at %.0f, %.0f past it" % [player.position.x, player.position.x - gap[3]])
	# Put down in the middle of the tunnel, he stays low and can slide out either way.
	for way in ["move_left", "move_right"]:
		await place(2300)
		Input.action_press("aim_down")
		await steps(4)
		player.position.x = 2455.0
		await steps(2)
		Input.action_release("aim_down")
		await steps(10)
		var stuck_low: bool = player.cramped and player.crouching and body.size.y == 17.0
		Input.action_press(way)
		await steps(3)
		Input.action_release(way)
		await steps(90)
		check("caught in the tunnel, %s slides him out" % way, stuck_low and not player.cramped and body.size.y == 26.0, "%.0f" % player.position.x)

	await place(1400)
	Input.action_press("move_right")
	await steps(30)
	Input.action_press("aim_down")
	await steps(2)
	check("a normal run does not skid", not player.skidding)
	Input.action_release("aim_down")
	Input.action_release("move_right")
	await place(1400)
	boost.refill()
	Input.action_press("core_speed")
	Input.action_press("move_right")
	await steps(30)
	Input.action_press("aim_down")
	await steps(6)
	Input.action_press("jump")
	await steps(3)
	check("he can jump out of a skid", not player.is_on_floor() and not player.skidding)
	for action in ["jump", "aim_down", "move_right", "core_speed"]:
		Input.action_release(action)
	await land()
	boost.max_stamina = 2.4
	boost.recharge_rate = 1.0
	await steps(180)
	check("upgrades raise the bar and the recharge", is_equal_approx(boost.stamina, 2.4), "%.2f" % boost.stamina)
	boost.max_stamina = 1.2
	boost.recharge_rate = 0.25
	boost.refill()

	# Camera.
	var camera: Camera2D = player.get_node("Camera")
	await place(1500)
	await steps(60)
	var level := camera.global_position.y
	var drift := 0.0
	Input.action_press("jump")
	for i in 60:
		await physics_frame
		drift = maxf(drift, absf(camera.global_position.y - level))
	Input.action_release("jump")
	check("camera stays level on a small jump", drift <= 1.0, "%.0f px" % drift)
	await core_near_floor([])
	var above := 999.0
	var below := 999.0
	for i in 90:
		await physics_frame
		var on_screen := player.global_position.y - camera.get_screen_center_position().y + 135.0
		above = minf(above, on_screen)
		below = minf(below, 270.0 - on_screen)
	check("camera keeps him in view on a core jump", above > 100.0 and below > 60.0, "%.0f px above his feet, %.0f px below" % [above, below])

	# Dropping through thin floors.
	await place(1075, -96)
	await steps(10)
	var high := player.position.y
	Input.action_press("aim_down")
	await steps(3)
	Input.action_press("jump")
	await steps(3)
	Input.action_release("jump")
	check("down and jump slips him through a thin floor", player.position.y > high + 2.0 and player.sprite.animation == &"droproll", "%s" % player.sprite.animation)
	Input.action_release("aim_down")
	await steps(40)
	check("  and he lands on the next one down", player.is_on_floor() and absf(player.position.y + 48.0) < 1.0, str(player.position))
	await steps(5)
	check("  which is solid again", player._passing.is_empty() and player.get_collision_exceptions().is_empty())
	await place(100)
	Input.action_press("aim_down")
	await steps(3)
	Input.action_press("jump")
	await steps(4)
	Input.action_release("jump")
	Input.action_release("aim_down")
	check("on a solid floor he jumps as usual", player.velocity.y < 0.0 or player.position.y < -5.0)

	await place(620)
	await steps(90)
	check("comes back after a fall", player.is_on_floor() and player.position.y < 1.0, str(player.position))

	# The second jump: again straight after landing from a first.
	await place(60)
	await steps(20)
	var first := await jump(60)
	var second := await jump(60)
	check("a second jump goes a little higher", second.height - first.height > 8.0 and second.height - first.height < 14.0, "%.1f then %.1f" % [first.height, second.height])
	check("  with a quick somersault", &"somersault" in second.seen and not &"somersault" in first.seen)
	var third := await jump(60)
	check("  and the third is ordinary again", absf(third.height - first.height) < 1.0 and not &"somersault" in third.seen, "%.1f" % third.height)
	await steps(20)
	player.second_jump_look = 0
	await jump(60)
	var plain := await jump(60)
	player.second_jump_look = 1
	check("  the regular look is just as high, with no flip", absf(plain.height - second.height) < 1.0 and not &"somersault" in plain.seen)
	await steps(20)
	await jump(60)
	await steps(12)
	var late := await jump(60)
	check("waiting too long gives an ordinary jump", absf(late.height - first.height) < 1.0, "%.1f" % late.height)
	await steps(20)
	await jump(60)
	Input.action_press("jump")
	var frames := []
	for i in 60:
		await physics_frame
		if i == 1:
			Input.action_release("jump")
		if player.sprite.animation == &"somersault":
			frames.append(player.sprite.frame)
		elif i > 5:
			break
	check("a tapped second jump still finishes its flip", not frames.is_empty() and frames[-1] >= 4, "%d frames, ended on %s" % [frames.size(), frames[-1] if frames else "none"])
	await place(2070)
	await steps(20)
	await jump(60)
	var short_of := player.position.y
	await jump(60)
	check("the 35 high ledge needs a second jump", short_of > -1.0 and player.position.y < -30.0, "%.0f then %.0f" % [short_of, player.position.y])
	await place(1560)
	await steps(20)
	Input.action_press("move_right")
	await steps(20)
	var run_first := await jump(60)
	var run_second := await jump(60)
	Input.action_release("move_right")
	check("it works at a run", run_second.height - run_first.height > 8.0 and run_second.distance > run_first.distance, "%.1f then %.1f high, %.0f then %.0f far" % [run_first.height, run_second.height, run_first.distance, run_second.distance])
	await place(60)
	await steps(20)
	player.position.y = -60.0
	await steps(40)

	print("%d failed" % failures)
	quit(1 if failures else 0)
