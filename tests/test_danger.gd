extends SceneTree
## Checks the coloured attacks: what stops each one, and what gets him out of its way. Run with:
## godot --headless --path . --fixed-fps 60 -s tests/test_danger.gd

var room: Node
var player: CharacterBody2D
var droid: Enemy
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
	droid.set_physics_process(true)
	for node in droid.get_parent().get_children():
		if node is Coal:
			node.set_physics_process(false)
			node.queue_free()
	droid.global_position = Vector2(droid_x, 0)
	droid.facing = 1 if x > droid_x else -1
	await steps(1)


const SHORT := 400


func until(test: Callable, limit := SHORT) -> bool:
	for i in limit:
		if test.call():
			return true
		await physics_frame
	return false


func air_dodge() -> void:
	await tap("jump", 2)
	await steps(2)
	await tap("jump", 2)


## The attack is under way. Hits it with his weapon, and says whether it carried on.
func shrugs_off_weapon() -> bool:
	var before := droid.state
	var health := droid.health
	droid.struck(Vector2.RIGHT, 1.0)
	await steps(3)
	return droid.health == health - 1.0 and droid.state == before


## Pushes it with a real tap of the core, and says whether that stopped it.
func core_stops_it() -> bool:
	var level := droid.danger
	await tap("core", 2)
	await steps(6)
	return level != Enemy.Danger.NONE and droid.danger == Enemy.Danger.NONE and droid.state in [Enemy.State.STAGGER, Enemy.State.THROWN]


func _run() -> void:
	await process_frame
	room.get_node("Pushables/Stoker2").queue_free()
	for thing in room.get_node("Pushables").get_children():
		if thing is CoreObject:
			thing.queue_free()
	var stoker: Stoker = room.get_node("Pushables/Stoker1")
	var burr := Burr.new()
	burr.position = Vector2(700, 0)
	room.get_node("Pushables").add_child(burr)
	droid = stoker
	burr.set_physics_process(false)
	await steps(5)
	var health: Node = player.health
	var power: Node = player.power

	# Yellow, from the Burr.
	stoker.set_physics_process(false)
	stoker.global_position = Vector2(1000, 0)
	droid = burr
	await place(300, 380)
	burr._pounces = 2
	check("every third pounce is a yellow one", await until(func() -> bool: return burr.danger == Enemy.Danger.YELLOW))
	await steps(12)
	check("  with a yellow outline", burr._edges[0].visible and burr._edges[0].material.get_shader_parameter("tint").g > 0.8)
	check("  his weapon hurts it but doesn't stop it", await shrugs_off_weapon())
	var warned := 0
	while burr.state == Burr.State.WINDUP:
		await physics_frame
		warned += 1
	await until(func() -> bool: return health.health < 5.0, 60)
	check("  it hits for 1.5", health.health == 3.5, "%.1f left" % health.health)
	check("  and the colour goes when it lands", await until(func() -> bool: return burr.danger == Enemy.Danger.NONE, 60))
	await place(300, 370)
	burr._pounces = 2
	await until(func() -> bool: return burr.danger == Enemy.Danger.YELLOW)
	await steps(10)
	check("a core push stops a yellow pounce", await core_stops_it())
	await until(func() -> bool: return burr.state == Burr.State.STAGGER, 90)
	var dazed := 0
	while burr.state == Burr.State.STAGGER and dazed < 200:
		await physics_frame
		dazed += 1
	check("  and leaves it dazed", dazed > 50 and health.health == 5.0, "%.2f s on the ground" % (dazed / 60.0))
	await place(300, 380)
	burr._pounces = 2
	await until(func() -> bool: return burr.state == Burr.State.POUNCE)
	check("  even in mid-leap", burr.danger == Enemy.Danger.YELLOW and await core_stops_it() and health.health == 5.0)
	await place(300, 380)
	burr._pounces = 2
	await until(func() -> bool: return burr.state == Burr.State.POUNCE)
	await steps(2)
	Input.action_press("move_right")
	await air_dodge()
	let_go()
	await steps(30)
	check("  and he can dodge through it", health.health == 5.0, "%.1f left" % health.health)

	# Yellow, from the Stoker.
	burr.set_physics_process(false)
	burr.global_position = Vector2(1000, 0)
	droid = stoker
	await place(300, 430)
	stoker._turn = 1
	check("the Stoker's second attack is a yellow one", await until(func() -> bool: return stoker.danger == Enemy.Danger.YELLOW and stoker.state == Stoker.State.AIM))
	await steps(10)
	check("  his weapon doesn't stop it", await shrugs_off_weapon())
	await place(340, 430)
	stoker._turn = 1
	await until(func() -> bool: return stoker.state == Stoker.State.AIM)
	await steps(10)
	check("  the core does, even at level 1", power.core_level == 1 and await core_stops_it())
	await place(300, 430)
	stoker._turn = 1
	await until(func() -> bool: return stoker.state == Stoker.State.AIM)
	Input.action_press("aim_down")
	await steps(6)
	Input.action_press("core")
	var before: int = power.absorbed
	await until(func() -> bool: return power.absorbed > before, 200)
	await steps(20)
	check("  its big coal can be absorbed", power.absorbed == before + 1 and health.health == 5.0)
	let_go()
	await place(300, 430)
	stoker._turn = 1
	await until(func() -> bool: return health.health < 5.0, 500)
	check("  or hits for 1.5", health.health == 3.5, "%.1f left" % health.health)

	# Orange.
	await place(400, 418)
	stoker._go(Stoker.State.CHASE)
	check("steam is orange", await until(func() -> bool: return stoker.danger == Enemy.Danger.ORANGE, 60))
	check("  his weapon doesn't stop it", await shrugs_off_weapon())
	await tap("core", 2)
	await steps(6)
	check("  nor does the core", stoker.danger == Enemy.Danger.ORANGE and stoker.state in [Stoker.State.WINDUP, Stoker.State.STEAM])
	await until(func() -> bool: return health.health < 5.0, 90)
	check("  and it hits for 2", health.health == 3.0, "%.1f left" % health.health)
	power.core_level = 3
	await place(400, 418)
	stoker._go(Stoker.State.CHASE)
	await until(func() -> bool: return stoker.danger == Enemy.Danger.ORANGE, 60)
	Input.action_press("core")
	await steps(8)
	Input.action_press("aim_up")
	await steps(8)
	check("  nor can he lift it out of it, at any level", power.lifted.is_empty() and stoker.danger == Enemy.Danger.ORANGE)
	power.core_level = 1
	await place(400, 418)
	stoker._go(Stoker.State.CHASE)
	await until(func() -> bool: return stoker.state == Stoker.State.WINDUP and stoker._time > 0.3, 90)
	await air_dodge()
	await steps(20)
	check("  but he can dodge it", health.health == 5.0, "%.1f left" % health.health)

	# Red.
	await place(300, 430)
	stoker._turn = 3
	check("for its red one it rolls in close", await until(func() -> bool: return stoker.danger == Enemy.Danger.RED) and stoker.position.x < 380.0, "%.0f px away" % (stoker.position.x - player.position.x))
	check("  and shows how far it will reach", is_instance_valid(stoker._zone) and stoker._zone.radius == stoker.overload_range)
	await steps(10)
	check("  his weapon doesn't stop it", await shrugs_off_weapon())
	await tap("core", 2)
	await steps(6)
	check("  nor does the core", stoker.danger == Enemy.Danger.RED and stoker.state == Stoker.State.OVERLOAD)
	await until(func() -> bool: return stoker._time > stoker.overload_time - 0.13)
	await air_dodge()
	await until(func() -> bool: return stoker.state == Stoker.State.BLAST, 60)
	check("  nor can he dodge it", player.health.health == 2.0 and stoker.state == Stoker.State.BLAST, "%.1f left" % health.health)
	check("  and it is burnt out for longer afterwards", await until(func() -> bool: return stoker.state == Stoker.State.TIRED, 60) and stoker._burnt > stoker.tired_time)
	await place(300, 430)
	stoker._turn = 3
	await until(func() -> bool: return stoker.danger == Enemy.Danger.RED)
	# He stands right next to it, and takes a third of a second to notice.
	player.position.x = stoker.position.x - 6.0
	await steps(20)
	Input.action_press("move_left")
	await until(func() -> bool: return stoker.state == Stoker.State.BLAST)
	let_go()
	await steps(20)
	check("  he can outrun it, even from right beside it", health.health == 5.0, "%.0f px away" % absf(stoker.position.x - player.position.x))
	await place(300, 430)
	stoker._turn = 3
	await until(func() -> bool: return stoker.danger == Enemy.Danger.RED)
	stoker.struck(Vector2.RIGHT, 99.0)
	await steps(5)
	check("  and killing it calls it off", stoker.danger == Enemy.Danger.NONE and not is_instance_valid(stoker._zone) and health.health == 5.0)

	print("%d failed" % failures)
	quit(failures)
