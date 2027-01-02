extends SceneTree
## Checks the Stoker, and what each core level can lift. Run with:
## godot --headless --path . --fixed-fps 60 -s tests/test_droid.gd

var room: Node
var player: CharacterBody2D
var droid: Stoker
var failures := 0


func _initialize() -> void:
	room = load("res://scenes/droid_room.tscn").instantiate()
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
	for action in ["move_left", "move_right", "aim_up", "aim_down", "jump", "attack", "core", "heal", "core_speed"]:
		Input.action_release(action)


func tap(action: String, hold := 3) -> void:
	Input.action_press(action)
	await steps(hold)
	Input.action_release(action)


## Puts him and the droid somewhere, both fresh.
func place(x: float, droid_x: float, y := 0.0) -> void:
	let_go()
	await steps(8)
	player.power.cancel()
	player.gimer.cancel()
	player.revive()
	player._safe = 0.0
	player.position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	player.facing = 1 if droid_x > x else -1
	player.energy.refill()
	player.gimer.refill()
	droid.reset()
	for node in droid.get_parent().get_children():
		if node is Coal:
			node.set_physics_process(false)
			node.queue_free()
	droid.global_position = Vector2(droid_x, 0)
	droid.facing = 1 if x > droid_x else -1
	await steps(1)


## Waits until it is in a state, or gives up.
func wait_for(state: int, limit := 400) -> bool:
	for i in limit:
		if droid.state == state:
			return true
		await physics_frame
	return false


func lift() -> void:
	Input.action_press("core")
	await steps(8)
	Input.action_press("aim_up")
	await steps(4)
	Input.action_release("aim_up")


## Taps the core when the nearest coal is this far off.
func tap_at_coal(distance: float) -> bool:
	for i in 200:
		for node in droid.get_parent().get_children():
			if node is Coal and not node.his and absf(node.global_position.x - player.position.x) < distance:
				var before: int = player.power.returned
				await tap("core", 2)
				await steps(8)
				return player.power.returned > before
		await physics_frame
	return false


func _run() -> void:
	await process_frame
	room.get_node("Pushables/Stoker2").queue_free()
	for thing in room.get_node("Pushables").get_children():
		if thing is CoreObject:
			thing.queue_free()
	droid = room.get_node("Pushables/Stoker1")
	await steps(5)
	var health: Node = player.health
	var gimer: Node = player.gimer
	var power: Node = player.power

	# Shooting.
	await place(300, 440)
	check("it sees him and takes aim", await wait_for(Stoker.State.AIM))
	var warned := 0
	while droid.state == Stoker.State.AIM:
		await physics_frame
		warned += 1
	check("  with a clear warning", warned > 36, "%.2f s" % (warned / 60.0))
	var most := 0
	for i in 60:
		await physics_frame
		var flying := 0
		for node in droid.get_parent().get_children():
			flying += int(node is Coal)
		most = maxi(most, flying)
	check("  then fires a burst", most >= 2, "%d in the air at once" % most)
	check("  and is burnt out for a while", await wait_for(Stoker.State.TIRED, 60))
	check("the coals hurt him", health.health == 4.0, "%.0f left" % health.health)

	# It keeps away.
	await place(400, 460)
	droid._go(Stoker.State.CHASE)
	await steps(45)
	check("it backs away when he is near", droid.position.x - player.position.x > 75.0, "%.0f px apart" % (droid.position.x - player.position.x))

	# Absorbing, with the real thing.
	await place(300, 430)
	gimer.gimer = 0.0
	await wait_for(Stoker.State.AIM)
	Input.action_press("aim_down")
	await steps(6)
	Input.action_press("core")
	var before: int = power.absorbed
	await wait_for(Stoker.State.TIRED)
	await steps(30)
	check("the absorb takes the whole burst", power.absorbed - before == 3 and health.health == 5.0, "%d absorbed, %.0f health" % [power.absorbed - before, health.health])
	check("  and feeds his gimer", gimer.gimer > 36.0, "%.0f" % gimer.gimer)
	let_go()

	# Cover.
	await place(160, 290)
	Input.action_press("aim_down")
	await wait_for(Stoker.State.TIRED)
	await steps(40)
	check("crouching behind something works", health.health == 5.0)
	let_go()

	# Dodging.
	await place(300, 440)
	player.energy.energy = 40.0
	await wait_for(Stoker.State.FIRE)
	var saved := false
	for i in 120:
		await physics_frame
		for node in droid.get_parent().get_children():
			if node is Coal and absf(node.global_position.x - player.position.x) < 26.0 and not saved:
				saved = true
				await tap("jump", 2)
				await steps(2)
				Input.action_press("move_right")
				await tap("jump", 2)
				let_go()
				player._safe = 3.0
	check("he can dodge through a coal", health.health == 5.0)

	# Knocking coals back.
	await place(300, 440)
	player.energy.refill()
	await wait_for(Stoker.State.FIRE)
	var sent := await tap_at_coal(40.0)
	check("a well-timed push knocks a coal back", sent and power.returned == 1 and health.health == 5.0)
	check("  for no energy", player.energy.energy > 97.0, "%.0f" % player.energy.energy)
	await wait_for(Stoker.State.STAGGER, 90)
	check("  and it hits the droid for 3", droid.health == droid.max_health - 3.0, "%.0f left" % droid.health)
	check("  which puts its furnace out", await wait_for(Stoker.State.TIRED, 60))
	await place(300, 440)
	await wait_for(Stoker.State.FIRE)
	var before_early: int = power.returned
	await tap_at_coal(80.0)
	await steps(50)
	check("too early does nothing", power.returned == before_early and health.health == 4.0, "%.0f health" % health.health)
	await place(300, 440)
	await wait_for(Stoker.State.FIRE)
	before_early = power.returned
	player.facing = -1
	await tap_at_coal(40.0)
	await steps(30)
	check("nor does pushing the wrong way", power.returned == before_early and health.health == 4.0)

	# Steam.
	await place(400, 420)
	droid._go(Stoker.State.CHASE)
	check("too close, it swells up", await wait_for(Stoker.State.WINDUP, 40))
	Input.action_press("aim_down")
	await steps(4)
	Input.action_press("core")
	await wait_for(Stoker.State.STEAM)
	await steps(4)
	check("  and its steam can't be absorbed", health.health == 4.0)
	let_go()

	# Hitting it.
	await place(400, 424)
	droid._burn_out()
	var stood := droid.position.x
	await tap("attack")
	await steps(6)
	check("a hit stuns it on the spot", droid.state == Stoker.State.STAGGER and droid.health == droid.max_health - 1.0 and absf(droid.position.x - stood) < 1.0)
	for i in 3:
		await steps(8)
		droid.struck(Vector2.RIGHT, 1.0)
	await steps(24)
	check("  hitting it while burnt out doesn't wake it", droid.state == Stoker.State.TIRED, "%.1f s left" % droid._burnt)
	await place(400, 424)
	droid._burnt = 0.0
	droid._go(Stoker.State.AIM)
	for i in 3:
		droid.struck(Vector2.RIGHT, 1.0)
		await steps(4)
	check("  three quick hits and it lets off steam", await wait_for(Stoker.State.WINDUP, 40))
	await place(400, 480)
	await steps(20)
	droid._go(Stoker.State.AIM)
	await steps(10)
	droid.struck(Vector2.RIGHT, 1.0)
	await steps(2)
	check("a hit spoils its aim", droid.state == Stoker.State.STAGGER)

	# Core levels.
	await place(400, 450)
	check("he starts at core level 1", power.core_level == 1)
	droid._burn_out()
	Input.action_press("core")
	await steps(8)
	check("it gets only a faint outline", droid._outline > 0.0 and droid._outline < 0.5)
	Input.action_press("aim_up")
	await steps(4)
	Input.action_release("aim_up")
	await steps(6)
	check("  and strains, but can't be lifted", droid.state == Stoker.State.STAGGER and droid._straining > 0.0 and droid.position.y > -2.0 and power.lifted.is_empty())
	Input.action_press("move_right")
	await steps(3)
	stood = droid.position.x
	Input.action_release("core")
	await steps(30)
	check("  a push barely moves it", droid.position.x - stood > 1.0 and droid.position.x - stood < 40.0 and droid.position.y > -12.0, "%.0f px" % (droid.position.x - stood))
	await place(400, 440)
	droid._burn_out()
	droid.core_hurt(3.0, Vector2.UP)
	var highest := 0.0
	for i in 30:
		await physics_frame
		highest = minf(highest, droid.position.y)
	check("  and a slam hurts it but hardly lifts it", highest > -6.0 and droid.health == droid.max_health - 3.0, "%.0f px" % -highest)
	power.core_level = 2
	await place(400, 450)
	droid._burn_out()
	await lift()
	await steps(25)
	check("at level 2 he can lift it", droid.state == Stoker.State.HELD and droid.position.y < -18.0)
	var held := 0
	while droid.state == Stoker.State.HELD and held < 200:
		await physics_frame
		held += 1
	check("  until it struggles free", absf((held + 29) / 60.0 - 1.6) < 0.15 and power.mode == power.Mode.CHARGE, "%.1f s" % ((held + 29) / 60.0))
	Input.action_release("core")
	await steps(4)
	check("  which doesn't turn into a slam", power.act == power.Act.DROP)
	power.core_level = 3
	await place(900, 950)
	droid._burn_out()
	await lift()
	await steps(100)
	check("at level 3 he holds it for longer", droid.state == Stoker.State.HELD)
	Input.action_press("move_right")
	await steps(3)
	Input.action_release("core")
	await steps(40)
	check("  and a throw into a wall hurts it", droid.health < droid.max_health, "%.0f left" % droid.health)
	power.core_level = 1

	# Dying.
	await place(400, 480)
	gimer.gimer = 0.0
	droid.struck(Vector2.RIGHT, 99.0)
	await steps(4)
	var wheels := 0
	for node in droid.get_parent().get_children():
		wheels += int(node is CoreObject)
	check("it breaks, and its wheel comes off", droid.state == Stoker.State.DEAD and wheels == 1 and gimer.gimer >= 25.0)
	await steps(560)
	wheels = 0
	for node in droid.get_parent().get_children():
		wheels += int(node is CoreObject)
	check("  the wheel is cleared away and it comes back here", wheels == 0 and droid.state != Stoker.State.DEAD)

	await place(300, 440)
	seed(9)
	for i in 3600:
		if randf() < 0.12:
			Input.action_press(["core", "jump", "attack", "core_speed", "heal", "move_left", "move_right", "aim_up", "aim_down"].pick_random())
		if randf() < 0.16:
			Input.action_release(["core", "jump", "attack", "core_speed", "heal", "move_left", "move_right", "aim_up", "aim_down"].pick_random())
		if i % 600 == 0:
			power.core_level = power.core_level % 3 + 1
		await physics_frame
	let_go()
	droid.set_physics_process(false)
	await steps(260)
	var left := 0
	for node in droid.get_parent().get_children():
		left += int(node is Coal)
	check("a minute of random input leaves nothing stuck", not player.dead and player.is_on_floor() and not power.busy() and left == 0 and droid.position.x > 0.0 and droid.position.x < 1060.0 and droid.position.y > -240.0, "droid at %s" % droid.position)

	print("%d failed" % failures)
	quit(failures)
