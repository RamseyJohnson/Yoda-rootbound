extends SceneTree
## Checks his health, the gimer heal and the Burr. Run with:
## godot --headless --path . --fixed-fps 60 -s tests/test_fight.gd

var room: Node
var player: CharacterBody2D
var burr: Burr
var failures := 0


func _initialize() -> void:
	room = load("res://scenes/monster_room.tscn").instantiate()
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


func let_go() -> void:
	for action in ["move_left", "move_right", "aim_up", "aim_down", "jump", "attack", "core", "heal", "core_speed", "absorb"]:
		Input.action_release(action)


func tap(action: String, hold := 3) -> void:
	Input.action_press(action)
	await steps(hold)
	Input.action_release(action)


## Puts him and the Burr somewhere, both fresh.
func place(x: float, burr_x: float, y := 0.0) -> void:
	let_go()
	await steps(8)
	player.power.cancel()
	player.gimer.cancel()
	player.revive()
	player._safe = 0.0
	player.position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	player.facing = 1 if burr_x > x else -1
	player.energy.refill()
	player.gimer.refill()
	burr.reset()
	burr.global_position = Vector2(burr_x, 0)
	burr.facing = 1 if x > burr_x else -1
	await steps(1)


func _run() -> void:
	await process_frame
	room.get_node("ShotEmitter").set_physics_process(false)
	room.get_node("Pushables/Burr2").queue_free()
	for thing in room.get_node("Pushables").get_children():
		if thing is CoreObject:
			thing.queue_free()
	burr = room.get_node("Pushables/Burr1")
	burr._home = Vector2(400, 0)
	await steps(5)
	var health: Node = player.health
	var gimer: Node = player.gimer

	# It hunts him.
	await place(60, 400)
	await steps(60)
	check("it prowls while he is far away", burr.state == Burr.State.PROWL)
	await place(250, 400)
	var seen := {}
	var warned := 0.0
	for i in 400:
		await physics_frame
		seen[burr.state] = true
		if burr.state == Burr.State.WINDUP and not burr._biting:
			warned += 1.0 / 60.0
		if health.health < 5.0:
			break
	check("it sees him, chases, crouches and pounces", seen.has(Burr.State.ALERT) and seen.has(Burr.State.CHASE) and seen.has(Burr.State.WINDUP) and seen.has(Burr.State.POUNCE))
	check("  after a clear warning", warned > 0.35, "%.2f s" % warned)
	check("  and takes one point", health.health == 4.0)
	check("he is knocked back, away from it", player.velocity.x < -100.0 and player.velocity.y < 0.0 and player.sprite.animation == &"hurt_near", str(player.velocity))
	var from := player.position.x
	Input.action_press("move_right")
	await steps(8)
	check("  with no control for a moment", player.position.x < from - 12.0, "%.0f px" % (player.position.x - from))
	check("  and cannot be hurt again straight away", not player.take_hit(burr.position))
	let_go()

	# Standing still, he dies.
	await place(250, 330)
	for i in 1500:
		await physics_frame
		if player.dead:
			break
	check("left alone, it kills him", player.dead and health.health == 0.0)
	await steps(70)
	check("  he falls down", player.sprite.animation.begins_with("death") and player.sprite.frame == 5)
	check("  it stops attacking", burr.state == Burr.State.PROWL or burr.state == Burr.State.TIRED, str(burr.state))
	await steps(80)
	check("  then he comes back at the start, healthy", not player.dead and health.health == 5.0 and player.position.x < 100.0)

	# Dodging through it.
	await place(250, 320)
	player.energy.energy = 50.0
	while burr.state != Burr.State.POUNCE:
		await physics_frame
	await tap("jump", 2)
	await steps(5)
	Input.action_press("move_right")
	Input.action_press("jump")
	await steps(3)
	let_go()
	await steps(30)
	check("he can air dodge through a pounce", health.health == 5.0 and burr.position.x < player.position.x, "he is at %.0f, it is at %.0f" % [player.position.x, burr.position.x])
	check("  which gives core energy", player.energy.energy > 68.0, "%.0f" % player.energy.energy)

	# Hitting it.
	await place(250, 274)
	burr._go(Burr.State.TIRED)
	await tap("attack")
	await steps(6)
	var hit_at := burr.position.x
	check("a hit hurts it and stuns it", burr.health == 13.0 and burr.state == Burr.State.STAGGER, "%.0f left" % burr.health)
	check("  with a flash", burr._flash > 0.0)
	await steps(14)
	check("  without knocking it back, and it can't move", absf(burr.position.x - hit_at) < 1.0 and burr.state == Burr.State.STAGGER, "%.1f px" % (burr.position.x - hit_at))
	await steps(20)
	check("  only for a moment", burr.state != Burr.State.STAGGER)
	# Hit in mid-pounce, it drops.
	await place(250, 320)
	while burr.state != Burr.State.POUNCE:
		await physics_frame
	await steps(6)
	hit_at = burr.position.x
	burr.struck(Vector2.RIGHT, 1.0)
	await steps(15)
	check("a hit stops a pounce dead", absf(burr.position.x - hit_at) < 1.0 and health.health == 5.0)
	await place(250, 274)
	# Keep hitting: it springs away and can't be held there.
	var sprang := false
	var swings := 0
	for i in 500:
		if i % 12 == 0:
			player.position.x = burr.position.x - 22.0 * signf(burr.position.x - player.position.x + 0.01)
			player.facing = int(signf(burr.position.x - player.position.x))
			player._safe = 1.0
			Input.action_press("attack")
			swings += 1
		elif i % 12 == 4:
			Input.action_release("attack")
		await physics_frame
		sprang = sprang or burr.state == Burr.State.SPRING
		if burr.state == Burr.State.DEAD:
			break
	check("after a few hits it springs away", sprang)
	check("it takes a fair few hits to kill", burr.state == Burr.State.DEAD and swings > 7, "%d swings" % swings)
	let_go()
	await steps(40)
	check("  and falls over", burr._sprite.texture == burr._textures["death"] and burr._sprite.frame == 3)
	await steps(400)
	check("  then comes back in this room", burr.state != Burr.State.DEAD and burr.health == burr.max_health)

	# Defeating one feeds his gimer.
	await place(250, 300)
	gimer.gimer = 10.0
	burr.struck(Vector2.RIGHT, 99.0)
	check("defeating it gives gimer", gimer.gimer >= 35.0, "%.0f" % gimer.gimer)

	# The core works on it.
	await place(700, 760)
	burr._go(Burr.State.TIRED)
	Input.action_press("core")
	await steps(8)
	check("the core can reach it", burr._outline == 1.0)
	Input.action_press("aim_up")
	await steps(4)
	Input.action_release("aim_up")
	await steps(25)
	check("  and lift it", burr.state == Burr.State.HELD and burr.position.y < -18.0, "%.0f" % burr.position.y)
	await steps(60)
	check("  and it can't attack while held", health.health == 5.0)
	Input.action_press("move_right")
	await steps(4)
	Input.action_release("core")
	await steps(6)
	check("  and throw it", burr.state == Burr.State.THROWN and burr.velocity.x > 200.0, str(burr.velocity))
	let_go()
	await place(930, 985)
	burr._go(Burr.State.TIRED)
	Input.action_press("core")
	await steps(8)
	Input.action_press("aim_up")
	await steps(4)
	Input.action_release("aim_up")
	await steps(60)
	Input.action_press("move_right")
	await steps(4)
	Input.action_release("core")
	await steps(40)
	check("hitting a wall hard hurts it", burr.health < 14.0, "%.0f left" % burr.health)
	let_go()

	# Healing.
	await place(200, 400)
	burr.global_position = Vector2(1000, 0)
	health.health = 1.0
	Input.action_press("heal")
	await steps(30)
	check("holding Y makes him face us and bite the stick", player.sprite.animation == &"heal" and not player.sprite.flip_h and player.weapon.in_front.visible and gimer.bitten > 0.4)
	Input.action_release("heal")
	await steps(3)
	check("  letting go early does nothing and keeps the gimer", health.health == 1.0 and gimer.full() and not gimer.busy())
	Input.action_press("heal")
	var took := 0
	while gimer.gimer > 50.0 and took < 300:
		await physics_frame
		took += 1
	check("  it takes about 2 seconds", absi(took - 120) < 5, "%.2f s" % (took / 60.0))
	check("  and empties the gauge", gimer.gimer < 2.0)
	await steps(40)
	check("  then gives back 3 points", health.health == 4.0)
	await steps(30)
	check("  and does not start again by itself", not gimer.busy())
	Input.action_release("heal")
	await tap("heal", 10)
	check("  it can't be used again until it has regrown", not gimer.busy() and health.health == 4.0)
	var was: float = gimer.gimer
	await steps(120)
	check("  which happens slowly", gimer.gimer - was > 4.0 and gimer.gimer - was < 6.0, "%.1f in 2 seconds" % (gimer.gimer - was))
	await place(200, 400)
	burr.global_position = Vector2(1000, 0)
	await tap("heal", 10)
	check("  and he can't waste it at full health", not gimer.busy() and gimer.full())
	health.health = 2.0
	Input.action_press("heal")
	await steps(60)
	player.take_hit(player.position + Vector2(20, 0))
	await steps(3)
	check("  being hit interrupts it, and he keeps the gimer", not gimer.busy() and gimer.full() and health.health == 1.0)
	let_go()

	# Everything at once, at random.
	await place(250, 400)
	seed(5)
	var deaths := 0
	for i in 3600:
		if randf() < 0.12:
			Input.action_press(["core", "jump", "attack", "core_speed", "heal", "absorb", "move_left", "move_right", "aim_up", "aim_down"].pick_random())
		if randf() < 0.16:
			Input.action_release(["core", "jump", "attack", "core_speed", "heal", "absorb", "move_left", "move_right", "aim_up", "aim_down"].pick_random())
		await physics_frame
		deaths += int(player.dead and player.dead_for < 0.02)
	let_go()
	# Take the Burr away, or it goes on attacking him while he stands there.
	burr.set_physics_process(false)
	await steps(200)
	check("a minute of random input leaves nothing stuck", not player.dead and player.is_on_floor() and not player.power.busy() and not gimer.busy() and player.position.y > -240.0 and absf(burr.position.x) < 1100.0, "%d deaths" % deaths)

	print("%d failed" % failures)
	quit(failures)
