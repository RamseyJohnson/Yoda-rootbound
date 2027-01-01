extends SceneTree
## Checks what B does on the ground, in the core room. Run with:
## godot --headless --path . --fixed-fps 60 -s tests/test_core.gd

const OPEN := 720.0

var room: Node
var player: CharacterBody2D
var power: Node
var energy: Node
var thing: CoreObject
var failures := 0


func _initialize() -> void:
	room = load("res://scenes/core_room.tscn").instantiate()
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


func stick(aim: Vector2) -> void:
	for pair in [["move_left", -aim.x], ["move_right", aim.x], ["aim_up", -aim.y], ["aim_down", aim.y]]:
		if pair[1] > 0.01:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func press(action := "core") -> void:
	Input.action_press(action)


func release(action := "core") -> void:
	Input.action_release(action)


## Puts him somewhere with full energy. Optionally puts one object near him, and nothing else nearby.
func place(x: float, facing := 1, y := 0.0) -> void:
	stick(Vector2.ZERO)
	for action in ["core", "jump", "attack"]:
		release(action)
	await steps(8)
	power.cancel()
	player.wall.let_go()
	player.revive()
	player._safe = 0.0
	player.position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	player.facing = facing
	await steps(4)
	energy.refill()


func spawn(offset: Vector2, weight := 1.0) -> CoreObject:
	if is_instance_valid(thing):
		thing.queue_free()
	thing = CoreObject.new()
	thing.weight = weight
	thing.position = player.position + offset
	room.add_child(thing)
	await steps(20)
	return thing


func _run() -> void:
	await process_frame
	await steps(5)
	power = player.power
	energy = player.energy
	for source in ["Dropper", "Lobber"]:
		room.get_node(source).set_physics_process(false)
	var emitter: Node2D = room.get_node("ShotEmitter")

	# Taps.
	await place(OPEN)
	await spawn(Vector2(50, -7))
	press()
	await steps(3)
	release()
	await steps(3)
	check("a tap is a quick push", power.act == power.Act.TAP and power.mode == power.Mode.ACT)
	await steps(2)
	check("  that shoves things ahead", thing.linear_velocity.x > 200.0, str(thing.linear_velocity))
	check("  and costs some energy", energy.energy < 90.0 and energy.energy > 80.0, "%.0f" % energy.energy)
	await place(OPEN)
	await spawn(Vector2(-50, -7))
	press()
	await steps(3)
	release()
	await steps(6)
	check("  but not things behind him", absf(thing.linear_velocity.x) < 5.0)
	for aim: Vector2 in [Vector2(0, -1), Vector2(1, -1), Vector2(-1, -1)]:
		await place(OPEN)
		await spawn(Vector2(0, -14) + aim.normalized() * 55.0)
		thing.global_position = player.position + Vector2(0, -14) + aim.normalized() * 55.0
		thing.linear_velocity = Vector2.ZERO
		stick(aim.normalized())
		press()
		await steps(3)
		release()
		await steps(4)
		check("tap with the stick at %s pushes that way" % aim, thing.linear_velocity.normalized().dot(aim.normalized()) > 0.9 or thing.global_position.distance_to(player.position) > 70.0, str(thing.linear_velocity))

	# Charging and lifting.
	await place(OPEN)
	await spawn(Vector2(60, -7))
	var rest := thing.global_position.y
	press()
	await steps(20)
	check("holding B charges", power.mode == power.Mode.CHARGE and player.sprite.animation == &"corecharge_near")
	check("  what he can reach is outlined", thing._outline == 1.0)
	stick(Vector2.UP)
	await steps(5)
	stick(Vector2.ZERO)
	await steps(35)
	check("tilting up lifts it", thing.held and rest - thing.global_position.y > 25.0 and player.sprite.animation == &"corelift_near", "%.0f px" % (rest - thing.global_position.y))
	release()
	await steps(3)
	check("letting go with the stick centred drops it", not thing.held and thing.gravity_scale == 1.0)
	await steps(50)
	check("  and it falls back down", absf(thing.global_position.y - rest) < 3.0 and thing._outline == 0.0)

	# All 16 directions.
	for facing: int in [1, -1]:
		var wrong: Array[String] = []
		for i in 16:
			var aim := Vector2.from_angle(i * PI / 8.0)
			await place(OPEN, facing)
			await spawn(Vector2(50.0 * facing, -7))
			press()
			await steps(8)
			stick(Vector2.UP)
			await steps(4)
			stick(Vector2.ZERO)
			await steps(30)
			stick(aim)
			await steps(4)
			release()
			var got := Vector2.ZERO
			for j in 12:
				await physics_frame
				if thing._flying > 0.0:
					got = thing.linear_velocity
					break
			var pulls := aim.x * facing < -0.01
			if got.length() < 200.0 or got.normalized().dot(aim) < 0.97 or power.act != (power.Act.PULL if pulls else power.Act.THROW):
				wrong.append("%d: %s" % [i, got])
		check("facing %s, lifted things fly in all 16 directions" % ("right" if facing > 0 else "left"), wrong.is_empty(), str(wrong))

	# How strong each way is.
	var speeds := {}
	for how in ["lifted", "not lifted", "quick", "heavy"]:
		await place(OPEN)
		await spawn(Vector2(50, -7), 6.0 if how == "heavy" else 1.0)
		press()
		await steps(12)
		if how != "not lifted":
			stick(Vector2.UP)
			await steps(4)
			stick(Vector2.ZERO)
			await steps(4)
		if how != "quick":
			await steps(70)
		stick(Vector2.RIGHT)
		await steps(3)
		release()
		for j in 12:
			await physics_frame
			if thing._flying > 0.0:
				break
		speeds[how] = thing.linear_velocity.length()
	check("lifting first is stronger, and so is charging for longer", speeds["lifted"] > speeds["not lifted"] * 1.5 and speeds["lifted"] > speeds["quick"] * 1.3, str(speeds))
	check("heavy things fly slower", speeds["heavy"] < speeds["lifted"] * 0.6)

	# Up already held when B is pressed: no lift, but a launch.
	await place(OPEN)
	await spawn(Vector2(50, -7))
	stick(Vector2.UP)
	await steps(10)
	press()
	await steps(40)
	check("up held from before does not lift", not thing.held)
	release()
	await steps(7)
	check("  but launches upwards", thing.linear_velocity.y < -150.0 and absf(thing.linear_velocity.x) < 60.0, str(thing.linear_velocity))

	# It goes off by itself.
	await place(OPEN)
	await spawn(Vector2(50, -7))
	press()
	var waited := 0
	while power.mode == power.Mode.CHARGE or waited < 3:
		await physics_frame
		waited += 1
		if waited > 200:
			break
	check("it goes off after 2 seconds even if B is held", absi(waited - 121) < 5, "%.2f s" % (waited / 60.0))
	check("  as a slam when nothing was aimed", power.act == power.Act.SLAM)
	check("  a full charge leaves some energy", energy.energy > 40.0 and energy.energy < 75.0, "%.0f" % energy.energy)
	await steps(60)
	check("  and does not start again until B is pressed again", power.mode == power.Mode.NONE)

	# The slam reaches both sides, and through a thin floor.
	await place(OPEN)
	await spawn(Vector2(-45, -7))
	press()
	await steps(40)
	stick(Vector2.DOWN)
	await steps(5)
	check("down still counts as a slam, and shows what is behind him", thing._outline > 0.0 and thing._outline < 1.0 and player.sprite.animation == &"corecharge_near")
	release()
	await steps(12)
	check("the slam throws things behind him away", thing.linear_velocity.x < -40.0, str(thing.linear_velocity))
	await steps(30)
	var under: CoreObject = room.get_node("Pushables/Under1")
	await place(985, 1, -52)
	check("he is on the thin floor", player.is_on_floor() and player.position.y < -50.0)
	press()
	await steps(40)
	release()
	var shaken := 0.0
	for i in 14:
		await physics_frame
		shaken = maxf(shaken, under.linear_velocity.length())
	check("the slam works through a thin floor", shaken > 60.0, "%.0f" % shaken)

	# Through thin walls, not thick ones.
	var behind: CoreObject = room.get_node("Pushables/BehindCrate")
	await place(415)
	press()
	await steps(3)
	release()
	await steps(6)
	check("it works through a thin wall", behind.linear_velocity.x > 100.0, str(behind.linear_velocity))
	behind.reset()
	power.thin_wall = 8.0
	await place(415)
	press()
	await steps(3)
	release()
	await steps(6)
	check("  but not one that is too thick", absf(behind.linear_velocity.x) < 20.0)
	power.thin_wall = 24.0

	# Catching.
	await place(OPEN)
	await spawn(Vector2(45, -170))
	thing.global_position = player.position + Vector2(45, -170)
	thing.linear_velocity = Vector2.ZERO
	press()
	while thing.global_position.y < -75.0:
		await physics_frame
	var falling := thing.linear_velocity.y
	check("holding B alone does not catch it", not thing.held and falling > 200.0, "%.0f a second" % falling)
	stick(Vector2.UP)
	await steps(4)
	stick(Vector2.ZERO)
	await steps(25)
	check("flicking up catches it in mid-air", thing.held and thing.global_position.y < -35.0 and absf(thing.linear_velocity.y) < 30.0, "at %.0f" % thing.global_position.y)
	stick(Vector2.RIGHT)
	await steps(3)
	release()
	await steps(7)
	check("  and he can throw it straight away", thing.linear_velocity.x > 250.0, str(thing.linear_velocity))
	# A miss can be tried again.
	await place(OPEN)
	await spawn(Vector2(400, -7))
	press()
	await steps(10)
	stick(Vector2.UP)
	await steps(12)
	stick(Vector2.ZERO)
	await steps(3)
	thing.global_position = player.position + Vector2(50, -60)
	await steps(2)
	stick(Vector2.UP)
	await steps(4)
	check("after a miss he can flick up again", thing.held)

	# Throwing things at enemies.
	var post: Node = room.get_node("Pushables/Post")
	await place(1010)
	await spawn(Vector2(40, -7))
	var hits: int = post.hits
	press()
	await steps(8)
	stick(Vector2.UP)
	await steps(4)
	stick(Vector2.ZERO)
	await steps(20)
	stick(Vector2.RIGHT)
	await steps(3)
	release()
	await steps(40)
	check("a thrown object hurts what it hits", post.hits > hits, "power %.1f" % post.last_power)

	# Shield.
	# Put loose things back, or one may roll into him.
	thing.queue_free()
	for node in room.get_node("Pushables").get_children():
		node.reset() if node.has_method(&"reset") else null
	await place(1230)
	emitter._shots.clear()
	emitter._timer = 0.6
	stick(Vector2.DOWN)
	await steps(10)
	check("he crouches", player.crouching)
	press()
	await steps(5)
	check("crouch and B starts the absorb, standing", power.absorbing() and player.sprite.animation == &"coreabsorb_near" and not player._is_low())
	var stood := player.position.x
	var hurt: int = emitter.hits
	player.gimer.gimer = 0.0
	stick(Vector2.RIGHT)
	var before: float = energy.energy
	var pulled := 0
	var smallest := 99.0
	while power.absorbed < 1 and power.absorbing():
		await physics_frame
		for node in room.get_children():
			if node is DrawnShot:
				pulled += 1
				smallest = minf(smallest, node.global_position.distance_to(power.hand()))
	check("a shot is drawn in to his hand", power.absorbed == 1 and emitter.hits == hurt and pulled > 4 and smallest < 12.0, "over %d frames, %.0f energy left of %.0f" % [pulled, energy.energy, before])
	check("  which feeds his gimer", player.gimer.gimer >= 12.0, "%.0f" % player.gimer.gimer)
	check("  and he cannot move while he does it", absf(player.position.x - stood) < 0.5, "%.2f" % (player.position.x - stood))
	check("  but it does not stop teeth", player.take_hit(player.position + Vector2(20, 0)) and player.health.health == 4.0 and not power.absorbing())
	await place(1230)
	emitter._shots.clear()
	emitter._timer = 0.6
	stick(Vector2.DOWN)
	await steps(10)
	press()
	for i in 900:
		await physics_frame
		if not power.absorbing() and i > 5:
			break
	check("  it ends when his energy runs out", not power.absorbing() and energy.energy < 5.0 and power.absorbed > 3, "%d absorbed" % power.absorbed)
	await steps(150)
	check("  and then shots hurt", emitter.hits > hurt)
	await place(1230, -1)
	stick(Vector2.DOWN)
	await steps(8)
	press()
	hurt = emitter.hits
	await steps(110)
	check("it does not cover his back", emitter.hits > hurt)

	# Energy.
	await place(OPEN)
	energy.energy = 1.0
	press()
	await steps(3)
	check("with no energy nothing happens", power.mode == power.Mode.NONE and energy.denied > 0.0)
	release()
	await steps(60)
	check("it refills", energy.energy > 5.0, "%.0f after a second" % energy.energy)
	await steps(300)
	check("  completely in about 5 seconds", energy.energy == energy.max_energy)

	# Getting out of it.
	await place(OPEN)
	await spawn(Vector2(50, -7))
	press()
	await steps(10)
	stick(Vector2.UP)
	await steps(10)
	press("jump")
	await steps(3)
	check("jumping cancels it and lets go", power.mode == power.Mode.NONE and not thing.held and player.velocity.y < 0.0)

	# Random input must never leave anything stuck.
	await place(OPEN)
	seed(3)
	for i in 1500:
		if randf() < 0.1:
			press(["core", "jump", "attack", "core_speed"].pick_random())
		if randf() < 0.1:
			release(["core", "jump", "attack", "core_speed"].pick_random())
		if randf() < 0.08:
			stick(Vector2.from_angle(randf() * TAU) if randf() < 0.7 else Vector2.ZERO)
		await physics_frame
	for action in ["core", "jump", "attack", "core_speed"]:
		release(action)
	stick(Vector2.ZERO)
	await steps(60)
	var stuck := 0
	for node in room.get_node("Pushables").get_children():
		if node is CoreObject and (node.held or node.gravity_scale != 1.0 or node._outline > 0.0):
			stuck += 1
	check("after 25 seconds of random input nothing is stuck", stuck == 0 and power.mode == power.Mode.NONE, "%d stuck" % stuck)

	print("%d failed" % failures)
	quit(failures)
