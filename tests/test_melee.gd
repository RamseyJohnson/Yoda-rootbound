extends SceneTree
## Plays the melee moves with simulated input.
## Run: godot --headless --path . --fixed-fps 60 -s tests/test_melee.gd

const ACTIONS := ["move_left", "move_right", "aim_up", "aim_down", "jump", "core", "attack", "core_speed"]

var room: Node2D
var player: CharacterBody2D
var melee: Node
var post: Node2D
var failures := 0


func _initialize() -> void:
	room = load("res://scenes/test_room.tscn").instantiate()
	root.add_child(room)
	player = room.get_node("Player")
	melee = player.get_node("Melee")
	post = room.get_node("Pushables/Post")
	_run()


func check(label: String, ok: bool, detail := "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func release_all() -> void:
	for action in ACTIONS:
		Input.action_release(action)


## Puts him on the floor at x, rested, with nothing pressed.
func place(x: float, facing := 1) -> void:
	release_all()
	player.position = Vector2(x, 0)
	player.velocity = Vector2.ZERO
	player.wall.let_go()
	player.revive()
	player._safe = 0.0
	melee.cancel()
	await steps(40)
	player.facing = facing
	await steps(2)


func stick(direction: Vector2) -> void:
	for pair in [["move_left", -direction.x], ["move_right", direction.x], ["aim_up", -direction.y], ["aim_down", direction.y]]:
		if pair[1] > 0.01:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func tap(action := "attack", hold := 2) -> void:
	Input.action_press(action)
	await steps(hold)
	Input.action_release(action)


## Whether a weapon layer has anything drawn on its current frame.
func shown(layer: Sprite2D) -> bool:
	if not layer.visible:
		return false
	var cell := Rect2i(layer.frame * 96, 0, 96, 80)
	return not layer.texture.get_image().get_region(cell).is_invisible()


func finish() -> int:
	var frames := 0
	while melee.active and frames < 200:
		await physics_frame
		frames += 1
	return frames


func _run() -> void:
	await steps(5)

	# Combo.
	await place(122)
	var seen: Array[StringName] = []
	var powers: Array[float] = []
	var hits: int = post.hits
	for i in 110:
		if i % 7 == 0:
			Input.action_press("attack")
		elif i % 7 == 2:
			Input.action_release("attack")
		await physics_frame
		if melee.active and (seen.is_empty() or seen[-1] != melee.attack):
			seen.append(melee.attack)
		if post.hits > hits:
			hits = post.hits
			powers.append(post.last_power)
	check("tapping X loops a three-hit combo", seen.slice(0, 4) == [&"jab1", &"jab2", &"jab3", &"jab1"], str(seen))
	check("the third hit is stronger", powers.slice(0, 4) == [1.0, 1.0, 2.0, 1.0], str(powers))

	# Charge.
	await place(122)
	Input.action_press("attack")
	await steps(30)
	check("holding X charges", melee.charging and melee.frame == 1)
	await steps(35)
	Input.action_release("attack")
	await finish()
	check("a full charge hits for three times as much", is_equal_approx(post.last_power, 3.0), "%.1f" % post.last_power)
	check("leaves the stick in his right hand", player.armed and shown(player.weapon.in_front) and not shown(player.weapon.behind))
	await place(178, -1)
	check("and when he faces left", shown(player.weapon.behind) and not shown(player.weapon.in_front))

	# Strong attacks.
	await place(122)
	await tap()
	var quick := await finish()
	for case in [[Vector2.RIGHT, &"side"], [Vector2.UP, &"up"], [Vector2.DOWN, &"down"]]:
		await place(126)
		stick(case[0])
		await tap()
		stick(Vector2.ZERO)
		check("flick and X: %s" % case[1], melee.attack == case[1], str(melee.attack))
		var frames := await finish()
		check("  strong, and slower than a jab", post.last_power == 3.0 and frames > quick * 1.5, "power %.1f, %d frames against %d" % [post.last_power, frames, quick])
	await place(126)
	Input.action_press("attack")
	await steps(2)
	stick(Vector2.RIGHT)
	await steps(2)
	check("a flick just after X also counts", melee.attack == &"side", str(melee.attack))
	release_all()
	await finish()
	await place(178, 1)
	stick(Vector2.LEFT)
	await tap()
	stick(Vector2.ZERO)
	check("a flick behind turns him round", melee.attack == &"side" and player.facing == -1)
	await finish()
	await place(118)
	stick(Vector2.RIGHT)
	Input.action_press("attack")
	await steps(3)
	stick(Vector2.ZERO)
	await steps(70)
	Input.action_release("attack")
	await finish()
	check("strong attacks charge too", is_equal_approx(post.last_power, 6.0), "%.1f" % post.last_power)
	await place(1400)
	stick(Vector2.RIGHT)
	await tap()
	await steps(8)
	check("he is committed to a strong attack", melee.active and melee.attack == &"side")
	release_all()
	await finish()
	await place(1400)
	stick(Vector2.RIGHT)
	await steps(25)
	await tap()
	check("holding forward gives the light dash slash", melee.attack == &"lunge", str(melee.attack))
	await steps(18)
	release_all()
	await tap()
	await steps(14)
	check("  and the next tap starts the combo", melee.attack == &"jab1", str(melee.attack))
	await finish()
	await place(1400)
	stick(Vector2.UP)
	await steps(25)
	await tap()
	check("holding up gives the light upward swing", melee.attack == &"up_light", str(melee.attack))
	release_all()
	await finish()

	# How far he dashes: held forward from a standstill, flicked, and flicked with a full charge.
	var went: Array[float] = []
	for how in ["held", "flicked", "charged"]:
		await place(1400)
		stick(Vector2.RIGHT)
		if how == "held":
			await steps(1)
			melee._flick_timer = 0.0
		var start := player.position.x
		await tap("attack", 70 if how == "charged" else 2)
		release_all()
		await finish()
		went.append(player.position.x - start)
	check("dash slashes cover ground, further when stronger", went[0] > 30.0 and went[1] > went[0] and went[2] > went[1] and went[2] < 140.0, "%.0f, %.0f and %.0f px" % went)
	await place(100)
	stick(Vector2.RIGHT)
	hits = post.hits
	await tap()
	release_all()
	await finish()
	check("he stops short to slash what is in the way", post.hits == hits + 1 and player.position.x < 160.0, "%.0f" % player.position.x)
	await place(408)
	stick(Vector2.RIGHT)
	await tap()
	release_all()
	var quickest := 0.0
	for i in 40:
		await physics_frame
		if not player.is_on_floor():
			quickest = maxf(quickest, player.velocity.x)
	check("dashing off an edge does not throw him", quickest <= player.run_speed + 1.0, "%.0f" % quickest)

	# Crouch.
	await place(122)
	stick(Vector2.DOWN)
	await steps(15)
	check("holding down crouches", player.crouching and player.sprite.animation == &"crouch_near")
	var shape: RectangleShape2D = player.get_node("Collision").shape
	check("  and makes him a smaller target", shape.size.y < 20.0 and player.is_on_floor())
	await tap()
	check("X while crouched is the low attack", melee.attack == &"low", str(melee.attack))
	var low := await finish()
	check("  weak and fast", post.last_power == 0.5 and low < quick, "%d frames" % low)
	check("  and he stays down", player.crouching)
	stick(Vector2.ZERO)
	await steps(3)
	check("letting go stands him up", not player.crouching and shape.size.y == 26.0)

	# Air attacks in eight directions, facing both ways.
	for facing in [1, -1]:
		var right := 0
		for key: Vector2i in melee.AIR:
			await place(1420, facing)
			await tap("jump", 6)
			stick(Vector2(key.x * facing, key.y).normalized())
			await tap()
			stick(Vector2.ZERO)
			if melee.attack == melee.AIR[key] and player.facing == facing:
				right += 1
			else:
				print("      wanted %s got %s, facing %d" % [melee.AIR[key], melee.attack, player.facing])
			await finish()
		check("eight air attacks, facing %d" % facing, right == 8, "%d right" % right)
	await place(1420)
	await tap("jump", 6)
	await tap()
	check("no direction attacks ahead", melee.attack == &"air_f")
	await finish()
	await tap()
	check("one air attack per airtime", not melee.active or player.is_on_floor())

	# Float: time in the air with and without an attack.
	var airtime := []
	for attacking in [false, true]:
		await place(1420)
		await tap("jump", 12)
		if attacking:
			await tap()
		var frames := 0
		while not player.is_on_floor() and frames < 120:
			await physics_frame
			frames += 1
		airtime.append(frames + (14 if attacking else 12))
	check("an air attack buys some time", airtime[1] > airtime[0] + 3 and airtime[1] < airtime[0] * 2.2, "%d frames against %d" % [airtime[1], airtime[0]])

	# Refresh and pogo.
	var orb: Node2D = room.get_node("Pushables/Orb4")
	await place(104)
	player.position.y = -28
	player.velocity = Vector2.ZERO
	await steps(1)
	stick(Vector2.UP)
	await tap()
	stick(Vector2.ZERO)
	await steps(5)
	check("hitting something refreshes the air attack", orb.hits > 0 and melee.air_ready)
	for case in [[Vector2.DOWN, 0.0], [Vector2(1, 1).normalized(), -14.0], [Vector2(-1, 1).normalized(), 14.0]]:
		await place(104)
		player.position = orb.global_position + Vector2(case[1], -24)
		player.velocity = Vector2.ZERO
		player.dodge_ready = false
		player.facing = 1
		await steps(1)
		stick(case[0])
		await tap()
		stick(Vector2.ZERO)
		var rose := 0.0
		for i in 14:
			await physics_frame
			rose = minf(rose, player.velocity.y)
		check("pogo with %s" % melee.attack, rose < -200.0 and player.dodge_ready, "%.0f" % rose)

	# Across the gap on orbs alone.
	await place(770)
	stick(Vector2.RIGHT)
	while player.position.x < 786:
		await physics_frame
	Input.action_press("jump")
	var bounces := 0
	var was_rising := false
	for i in 400:
		await physics_frame
		if i == 8:
			Input.action_release("jump")
		var stones := [834.0, 884.0, 934.0, 1000.0]
		var next: float = stones[mini(bounces, 3)]
		# Steer over the next orb, then strike down when close above it.
		var gap := next - player.position.x
		var side := signf(gap) if absf(gap) > 4.0 else 0.0
		var strike: bool = player.velocity.y > 0.0 and player.position.y > -34.0 and absf(gap) < 20.0 and melee.air_ready
		stick(Vector2(0, 1) if strike else Vector2(side, 0))
		if strike and not Input.is_action_pressed("attack"):
			Input.action_press("attack")
		else:
			Input.action_release("attack")
		if player.velocity.y < -250.0 and not was_rising and i > 15:
			bounces += 1
		was_rising = player.velocity.y < -250.0
		if player.is_on_floor() and i > 20:
			break
	release_all()
	check("crosses the gap by pogo", player.is_on_floor() and player.position.x > 965.0 and bounces == 3, "%d bounces, %s" % [bounces, player.position.round()])

	# Swipes at core speed.
	await place(1310)
	player.core_speed.refill()
	post.position.x = 1500.0
	var struck_before: int = post.hits
	Input.action_press("core_speed")
	stick(Vector2.RIGHT)
	await steps(22)
	var swipes: Array[StringName] = []
	var slowest := 999.0
	for i in 40:
		if i % 10 == 0:
			Input.action_press("attack")
		elif i % 10 == 2:
			Input.action_release("attack")
		await physics_frame
		slowest = minf(slowest, player.velocity.x)
		if melee.active and melee.on_the_move() and (swipes.is_empty() or swipes[-1] != melee.attack):
			swipes.append(melee.attack)
		if melee.active and melee.on_the_move() and not player.legs.visible:
			check("legs are missing", false)
	check("X at core speed alternates forehand and backhand", swipes.size() >= 3 and &"run_fore" in swipes and &"run_back" in swipes, str(swipes))
	check("  without slowing him", slowest > player.run_speed * 1.55, "%.0f" % slowest)
	check("  and they hit", post.hits > struck_before and post.last_power == 1.0)
	release_all()
	await steps(40)
	await place(1310)
	player.core_speed.refill()
	var next: StringName = &"run_back" if swipes[-1] == &"run_fore" else &"run_fore"
	Input.action_press("core_speed")
	stick(Vector2.RIGHT)
	await steps(22)
	await tap()
	check("  and carry on alternating after a break", melee.attack == next, str(melee.attack))
	post.position.x = 150.0
	release_all()

	# Every drawing has as many frames as its timing.
	var matched := true
	for attack: StringName in melee.ATTACKS:
		for side: String in ["near", "far"]:
			var count: int = melee.ATTACKS[attack].times.size()
			var body: int = player.sprite.sprite_frames.get_frame_count(StringName("%s_%s" % [attack, side]))
			var held: int = player.weapon._sheets["%s_%s_front" % [attack, side]].get_width() / 96
			if body != count or held != count:
				matched = false
				print("      %s %s: %d timings, %d body, %d weapon" % [attack, side, count, body, held])
	check("drawings match their timings", matched)

	# Core and weapon.
	await place(1420)
	await tap("jump", 8)
	await tap("core", 3)
	check("the stick stays in his hand through a core push", player.armed and player.core != player.Core.READY and (shown(player.weapon.in_front) or shown(player.weapon.behind)))
	await steps(60)
	var held_through := true
	for move in [[], ["aim_up"], ["aim_down"]]:
		player.peaceful = 0.0
		player.energy.refill()
		for action in move:
			Input.action_press(action)
		await steps(6)
		Input.action_press("core")
		for i in 40:
			await physics_frame
			held_through = held_through and player.armed and (shown(player.weapon.in_front) or shown(player.weapon.behind))
		Input.action_release("core")
		for action in move:
			Input.action_release(action)
		for i in 34:
			await physics_frame
			held_through = held_through and player.armed
	check("  and through a charge, a lift and an absorb", held_through)
	player.put_weapon_away()
	await tap("core", 3)
	await steps(6)
	check("the core alone doesn't get it out", player.power.busy() and not player.armed)
	await steps(40)
	Input.action_press("attack")
	await physics_frame
	Input.action_release("attack")
	await steps(30)
	await steps(60)
	check("taking a hit interrupts an attack", await _interrupts())

	# Putting the weapon away by himself.
	var told := []
	player.weapon_going_away.connect(func(animated: bool) -> void: told.append(animated))
	Input.action_press("attack")
	await physics_frame
	Input.action_release("attack")
	for i in 200:
		await physics_frame
	check("he keeps his weapon out for a while after fighting", player.armed)
	for i in 120:
		await physics_frame
	check("  then puts it away by himself", not player.armed and not shown(player.weapon.in_front))
	check("  with an animation, as he is standing still", told == [true], str(told))
	told.clear()
	player.armed = true
	player.peaceful = player.put_away_after - 0.05
	Input.action_press("move_right")
	var stowed := false
	for i in 30:
		await physics_frame
		stowed = stowed or String(player.sprite.animation).begins_with("stow")
	Input.action_release("move_right")
	check("  on the move it just fades", not player.armed and not stowed and told == [false], str(told))
	await steps(20)
	told.clear()
	player.armed = true
	player.peaceful = player.put_away_after - 0.02
	await steps(8)
	check("  attacking while he puts it away keeps it out", String(player.sprite.animation).begins_with("stow"))
	await tap("attack", 3)
	await steps(30)
	check("    for another 4 seconds", player.armed and player.peaceful < 1.0)
	var foe := Burr.new()
	foe.position = player.position + Vector2(60, 0)
	player.add_sibling(foe)
	foe.set_physics_process(false)
	foe.state = Burr.State.CHASE
	player.armed = true
	player.peaceful = 0.0
	for i in 320:
		await physics_frame
	check("  but not while an enemy is after him", player.armed)
	foe.state = Burr.State.PROWL
	for i in 320:
		await physics_frame
	check("  only once it has lost him", not player.armed)
	foe.queue_free()

	print("%d failed" % failures)
	quit(1 if failures else 0)


func _interrupts() -> bool:
	await place(1420)
	await tap()
	var was: bool = melee.active
	player.take_hit()
	return was and not melee.active
