extends SceneTree
## Checks the down smash, the outward burst, the aimed absorb, and shooting back what he absorbs. Run with:
## godot --headless --path . --fixed-fps 60 -s tests/test_energy.gd

const ACTIONS := ["move_left", "move_right", "aim_up", "aim_down", "jump", "attack", "core", "heal", "core_speed", "absorb"]

var room: Node
var player: CharacterBody2D
var power: Node
var stored: StoredEnergy
var things: Node
var failures := 0


func _initialize() -> void:
	room = load("res://scenes/energy_room.tscn").instantiate()
	root.add_child(room)
	player = room.get_node("Player")
	things = room.get_node("Pushables")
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


func tap(action: String, hold := 2) -> void:
	Input.action_press(action)
	await steps(hold)
	Input.action_release(action)


func place(x: float, y := 0.0, facing := 1) -> void:
	for action in ACTIONS:
		Input.action_release(action)
	for node in things.get_children() + room.get_children():
		if node is Coal:
			node.set_physics_process(false)
			node.queue_free()
	await steps(8)
	power.cancel()
	player.revive()
	player._safe = 0.0
	player.position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	player.facing = facing
	player.energy.refill()
	for block in room.get_node("Blocks").get_children():
		if block.has_method(&"reset"):
			block.reset()
	for thing in things.get_children():
		if thing is CoreObject:
			thing.reset()
	await steps(20)


func smash(frames: int) -> void:
	stick(Vector2.DOWN)
	await steps(4)
	Input.action_press("core")
	await steps(frames)
	Input.action_release("core")
	await steps(8)


## Sends a coal at his middle from some way off, in the direction `from`.
func coal_from(from: Vector2, speed := 175.0) -> Coal:
	var middle := player.global_position + Vector2(0, -14)
	var coal := Coal.fire(middle + from * 100.0, -from * speed, 1.0)
	room.add_child(coal)
	return coal


func _run() -> void:
	await process_frame
	power = player.power
	stored = player.stored
	var emitter: Node = room.get_node("ShotEmitter")
	emitter.set_physics_process(false)
	emitter._shots.clear()
	var stoker: Stoker = things.get_node("Stoker1")
	stoker.set_physics_process(false)
	var sparks: Node = room.get_node("SparkEmitter")
	sparks.set_physics_process(false)
	var burr1: Burr = things.get_node("Burr1")
	burr1.set_physics_process(false)
	burr1.position = Vector2(380, 100)
	var cracked: Node = room.get_node("Blocks/Cracked")
	var health: Node = player.health

	# The down smash.
	await place(238)
	stick(Vector2.DOWN)
	await steps(4)
	Input.action_press("core")
	await steps(6)
	check("down and B winds up the smash", power.mode == power.Mode.SMASH and player.sprite.animation == &"smashcharge_near")
	await steps(30)
	Input.action_release("core")
	await steps(16)
	check("half a charge only shakes a cracked floor", not cracked.broken and cracked._cracks == 1 and player.is_on_floor())
	await place(238)
	await smash(62)
	check("nor does nearly a full one", not cracked.broken)
	await place(238)
	await smash(72)
	check("a full charge breaks it", cracked.broken)
	check("  for a lot of energy", player.energy.energy < 62.0 and player.energy.energy > 30.0, "%.0f left" % player.energy.energy)
	await steps(50)
	check("  and he drops through", player.position.y > 90.0 and player.is_on_floor(), "%.0f" % player.position.y)
	room.get_node("Blocks/Cracked").reset()
	await place(80)
	var left: CoreObject = things.get_node("Crate1")
	var right: CoreObject = things.get_node("Crate2")
	await smash(72)
	check("it throws things out both ways, and slightly up", left.linear_velocity.x < -60.0 and right.linear_velocity.x > 60.0 and left.linear_velocity.y < 0.0 and right.linear_velocity.y < 0.0, "%s %s" % [left.linear_velocity, right.linear_velocity])
	check("  and doesn't break ordinary floors", player.position.y > -1.0 and player.is_on_floor())
	var burr := Burr.new()
	burr.position = Vector2(110, 0)
	things.add_child(burr)
	await place(80)
	burr.reset()
	burr.position = Vector2(112, 0)
	burr._go(Burr.State.TIRED)
	burr.tired_time = 9.0
	await smash(72)
	await steps(4)
	check("  it hurts and throws a Burr", burr.health <= burr.max_health - 3.0 and burr.state == Burr.State.THROWN and burr.velocity.x > 80.0, "%.0f left" % burr.health)
	burr.queue_free()
	await place(80)
	Input.action_press("core")
	await steps(3)
	stick(Vector2.DOWN)
	await steps(3)
	check("B a moment before down still smashes", power.mode == power.Mode.SMASH)
	await place(80)
	await tap("jump", 10)
	stick(Vector2.DOWN)
	await tap("core", 2)
	await steps(2)
	check("in the air, down and B is still the core push", power.mode == power.Mode.NONE and player.core != player.Core.READY)

	# The burst.
	await place(80)
	Input.action_press("core")
	await steps(40)
	Input.action_release("core")
	await steps(4)
	check("holding B alone bursts outwards", power.act == power.Act.BURST and player.sprite.animation == &"coreburst_near")
	await steps(6)
	check("  throwing things both ways", left.linear_velocity.x < -60.0 and right.linear_velocity.x > 60.0)

	# Aiming the absorb.
	await place(1000)
	Input.action_press("absorb")
	await steps(3)
	check("with the stick centred he absorbs ahead", power.absorbing() and power.way == Vector2.RIGHT)
	var stood := player.position.x
	var poses := {}
	var right_way := true
	for i in 16:
		var aim := Vector2.from_angle(i * PI / 8.0)
		stick(aim)
		await steps(3)
		poses["%d %d" % [player.facing, player.sprite.frame]] = true
		var middle := player.global_position + Vector2(0, -14)
		if absf(power.way.angle_to(aim)) > 0.02 or not power.in_cone(middle + aim.rotated(deg_to_rad(28)) * 50.0) or power.in_cone(middle + aim.rotated(deg_to_rad(33)) * 50.0):
			right_way = false
		if power.hand().distance_to(middle) > 24.0 or aim.dot(power.hand() - middle) < 4.0:
			right_way = false
			print("      palm is off at ", i, " ", power.hand() - middle)
	check("  or in 16 directions, in a cone 60 degrees wide", right_way)
	check("  with a pose for each", poses.size() >= 16, "%d poses" % poses.size())
	check("  without moving", absf(player.position.x - stood) < 0.5)
	await tap("jump", 4)
	check("  or jumping, even once he lets go", player.is_on_floor())
	Input.action_release("absorb")
	stick(Vector2.ZERO)
	await steps(4)
	check("  and letting go ends it", power.mode == power.Mode.NONE and player.is_on_floor())

	# In mid-air.
	await place(960)
	stick(Vector2.RIGHT)
	await steps(12)
	await tap("jump", 12)
	while not player.is_on_floor():
		await physics_frame
	await tap("jump", 12)
	check("(he is somersaulting)", player.sprite.animation == &"somersault")
	Input.action_press("absorb")
	await steps(2)
	check("he can start in mid-air, cutting the somersault short", power.absorbing() and player.sprite.animation == &"coreabsorbair_near")
	var carried := player.velocity.x
	stick(Vector2(-1, -1).normalized())
	await steps(5)
	check("  he can't steer, but carries on", player.velocity.x > carried - 15.0 and carried > 100.0 and player.facing == -1, "%.0f then %.0f" % [carried, player.velocity.x])
	await steps(50)
	check("  and lands still absorbing", player.is_on_floor() and player.sprite.animation == &"coreabsorb_far")

	# Storing it.
	var caught := true
	for i in 16:
		var aim := Vector2.from_angle(i * PI / 8.0)
		if aim.y > 0.3:
			continue
		await place(700)
		Input.action_press("absorb")
		stick(aim)
		await steps(3)
		coal_from(aim)
		await steps(60)
		if stored.amount != 1.0 or health.health != 5.0:
			caught = false
			print("      missed the one from ", i)
	check("he catches coals from every side he can aim at", caught)
	check("one coal gives him one shot", stored.kind == &"fire" and stored.amount == 1.0 and stored.time_left > 4.0 and stored.time_left <= 5.0, "%.1f s" % stored.time_left)
	Input.action_release("absorb")
	stick(Vector2.ZERO)
	await steps(320)
	check("  for 5 seconds", stored.amount == 0.0)
	await place(700)
	Input.action_press("absorb")
	await steps(2)
	coal_from(Vector2.UP)
	await steps(50)
	check("one from outside the cone gets through", stored.amount == 0.0 and health.health == 4.0)
	await place(700)
	Input.action_press("absorb")
	await steps(2)
	var flashed := false
	for i in 4:
		coal_from(Vector2.RIGHT)
		for k in 45:
			await physics_frame
			flashed = flashed or stored.flash > 0.0
		if i == 2:
			check("three fill him up, for longer", stored.full() and stored.time_left > 8.0, "%.1f s" % stored.time_left)
			check("  with a white flash", flashed)
			check("  unhurt so far", health.health == 5.0)
	await steps(20)
	check("  and the fourth gets through", health.health == 4.0 and stored.amount == 3.0)

	# Shooting it back.
	await place(960)
	stoker.reset()
	stoker.position = Vector2(1080, 0)
	for i in 3:
		stored.add(Elements.PLASMA, 1.0)
	var full_time := stored.time_left
	await tap("core", 3)
	await steps(20)
	check("B alone is still a push", stored.amount == 3.0)
	Input.action_press("absorb")
	await steps(3)
	await tap("core", 2)
	await steps(2)
	var shots := 0
	for node in room.get_children():
		shots += int(node is EnergyShot)
	check("the trigger and B shoots one back", shots == 1 and stored.amount == 2.0)
	check("  and uses up a third of the time", stored.time_left < full_time * 0.67 and stored.time_left > full_time * 0.55, "%.1f s of %.1f" % [stored.time_left, full_time])
	await steps(40)
	check("  it hits for 3, and half as much again on a droid", stoker.health == stoker.max_health - 4.5, "%.1f left" % stoker.health)
	for i in 4:
		await tap("core", 2)
		await steps(20)
	check("  three in all, and no more", stored.amount == 0.0 and stoker.health == stoker.max_health - 13.5, "%.1f left" % stoker.health)
	check("  and B doesn't go off once he lets go", power.absorbing())
	Input.action_release("absorb")
	await steps(10)
	check("  not even late", power.mode == power.Mode.NONE)
	var target: Node2D = things.get_node("Target1")
	await place(target.position.x)
	stored.add(Elements.PLASMA, 1.0)
	Input.action_press("absorb")
	stick(Vector2.UP)
	await steps(4)
	await tap("core", 2)
	var coal: EnergyShot = null
	for node in room.get_children():
		if node is EnergyShot:
			coal = node
	check("it goes the way he aims", coal != null and coal.velocity.normalized().y < -0.95, str(coal.velocity) if coal else "")
	await place(700)
	stored.add(&"fire", 1.0)
	player.take_hit()
	await steps(5)
	check("being hurt doesn't lose it", stored.amount == 1.0)

	# Combining.
	await place(700)
	Input.action_press("absorb")
	await steps(2)
	coal_from(Vector2.RIGHT)
	await steps(45)
	var spark := coal_from(Vector2.RIGHT)
	spark.kind = Elements.ELECTRIC
	await steps(45)
	check("fire and electricity make plasma", stored.kind == Elements.PLASMA and stored.amount == 2.0, "%s %.0f" % [stored.kind, stored.amount])
	coal_from(Vector2.RIGHT)
	await steps(45)
	check("  and more of either adds to it", stored.kind == Elements.PLASMA and stored.amount == 3.0)
	await place(700)
	for i in 3:
		stored.add(Elements.ELECTRIC, 1.0)
	Input.action_press("absorb")
	await steps(2)
	coal_from(Vector2.RIGHT)
	await steps(45)
	check("full of one kind, he can still take in the other to combine them", stored.kind == Elements.PLASMA and stored.amount == 3.0 and health.health == 5.0)
	coal_from(Vector2.RIGHT)
	await steps(45)
	check("  but then he really is full", health.health == 4.0)

	# What plasma does.
	var door: Node = room.get_node("Blocks/Sealed")
	stoker.position = Vector2(1080, 0)
	for kind: StringName in [Elements.FIRE, Elements.ELECTRIC]:
		await place(1120)
		stored.add(kind, 1.0)
		Input.action_press("absorb")
		await steps(3)
		await tap("core", 2)
		await steps(70)
		check("%s can't open the sealed door" % kind, not door.open)
	await place(1000)
	stoker.reset()
	stoker.position = Vector2(1080, 0)
	stored.add(Elements.PLASMA, 1.0)
	Input.action_press("absorb")
	await steps(3)
	await tap("core", 2)
	await steps(90)
	check("plasma goes through a droid, and hits it half as hard again", stoker.health == stoker.max_health - 4.5, "%.1f left" % stoker.health)
	check("  and opens the door behind it", door.open)

	# Putting it in his weapon.
	await place(700)
	player.armed = false
	Input.action_press("absorb")
	await steps(3)
	await tap("attack", 2)
	await steps(20)
	check("the trigger and X does nothing with nothing stored", power.absorbing() and not player.armed and stored.weapon_kind == &"")
	for i in 2:
		stored.add(Elements.FIRE, 1.0)
	await tap("attack", 2)
	await steps(7)
	check("with fire, it goes into his stick", player.armed and stored.weapon_kind == Elements.FIRE and stored.amount == 0.0 and player.sprite.animation == &"imbue_near")
	check("  and shows on it", player.weapon.in_front.material != null)
	check("  for 4 seconds each", stored.weapon_left > 7.5 and stored.weapon_left <= 8.0, "%.1f s" % stored.weapon_left)
	Input.action_release("absorb")
	await steps(25)
	check("  without swinging it", not player.melee.active)
	await steps(470)
	check("  then goes out", stored.weapon_kind == &"" and player.weapon.in_front.material == null)
	await place(960)
	stored.add(Elements.ELECTRIC, 1.0)
	await tap("jump", 12)
	Input.action_press("absorb")
	await steps(2)
	await tap("attack", 2)
	await steps(7)
	check("it works in mid-air", player.sprite.animation == &"imbueair_near" and stored.weapon_kind == Elements.ELECTRIC)

	# Strengths and weaknesses.
	var results := {}
	for kind: StringName in [&"", Elements.FIRE, Elements.ELECTRIC, Elements.PLASMA]:
		for foe: Enemy in [burr1, stoker]:
			await place(960)
			foe.reset()
			foe.global_position = Vector2(982, 0)
			foe.set_physics_process(true)
			if foe is Stoker:
				foe._burn_out()
			else:
				foe._go(Burr.State.TIRED)
				foe.tired_time = 9.0
			if kind != &"":
				stored.add(kind, 1.0)
				stored.imbue()
			player.armed = true
			player.melee._combo_timer = 0.0
			await steps(2)
			await tap("attack", 2)
			await steps(8)
			results["%s %s" % [foe.folder, kind]] = [foe.max_health - foe.health, foe._burning > 0.0, foe._daze > 0.2]
			foe.set_physics_process(false)
			foe.global_position = Vector2(380 if foe is Burr else 1080, 100 if foe is Burr else 0)
	print("      ", results)
	check("his bare stick hits both for 1", results["burr "][0] == 1.0 and results["stoker "][0] == 1.0)
	check("fire hurts the Burr more and sets it alight", results["burr fire"][0] == 1.5 and results["burr fire"][1])
	check("  but does nothing extra to the droid", results["stoker fire"][0] == 1.0 and not results["stoker fire"][1])
	check("electricity hurts the droid more and stuns it for longer", results["stoker electric"][0] == 1.5 and results["stoker electric"][2])
	check("  but does nothing extra to the Burr", results["burr electric"][0] == 1.0 and not results["burr electric"][1] and not results["burr electric"][2])
	check("plasma hurts both more", results["burr plasma"][0] == 1.5 and results["stoker plasma"][0] == 1.5)
	await place(700)
	burr1.reset()
	burr1.global_position = Vector2(820, 0)
	burr1.set_physics_process(true)
	burr1.feel(Elements.FIRE)
	await steps(150)
	check("burning does 3 in all", burr1.health == burr1.max_health - 3.0, "%.0f left" % burr1.health)
	burr1.set_physics_process(false)
	burr1.global_position = Vector2(380, 100)

	# The two sticks.
	await place(700)
	health.health = 2.0
	player.gimer.refill()
	player.weapon.weapon = "stick"
	Input.action_press("heal")
	await steps(140)
	check("the plain stick can't heal him", health.health == 2.0)
	Input.action_release("heal")
	await steps(5)
	player.weapon.weapon = "gimer"
	stored.add(Elements.FIRE, 1.0)
	stored.imbue()
	Input.action_press("heal")
	await steps(5)
	check("the gimer stick can, and he puts it out first", player.gimer.busy() and stored.weapon_kind == &"")
	await steps(160)
	check("  for 3 points", health.health == 5.0)

	# Anything goes.
	await place(700)
	stoker.set_physics_process(true)
	sparks.set_physics_process(true)
	emitter.set_physics_process(true)
	seed(4)
	for i in 4800:
		if randf() < 0.14:
			Input.action_press(ACTIONS.pick_random())
		if randf() < 0.18:
			Input.action_release(ACTIONS.pick_random())
		await physics_frame
	for action in ACTIONS:
		Input.action_release(action)
	stoker.set_physics_process(false)
	emitter.set_physics_process(false)
	sparks.set_physics_process(false)
	await steps(300)
	check("random input leaves nothing stuck", not player.dead and player.is_on_floor() and not power.busy() and player.position.y < 130.0, str(player.position))

	print("%d failed" % failures)
	quit(failures)
