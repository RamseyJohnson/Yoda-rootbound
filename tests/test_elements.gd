extends SceneTree
## Checks what every kind of energy does, sent out and as a power-up, and swimming, climbing vines and swinging. Run with:
## godot --headless --path . --fixed-fps 60 -s tests/test_elements.gd

const ACTIONS := ["move_left", "move_right", "aim_up", "aim_down", "jump", "attack", "core", "heal", "core_speed", "absorb"]

var room: Node
var player: CharacterBody2D
var power: Node
var stored: StoredEnergy
var things: Node
var failures := 0


func _initialize() -> void:
	room = load("res://scenes/elements_room.tscn").instantiate()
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
		elif node is ThrownShot or node is SporeCloud or node is Storm or node is BurningGround or node is Vine or node is EnergyShot:
			node.queue_free()
	await steps(8)
	power.cancel()
	player.revive()
	player._safe = 0.0
	player.position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	player.facing = facing
	player.energy.refill()
	for block in room.get_node("Blocks").get_children() + room.get_node("Props").get_children():
		if block.has_method(&"reset"):
			block.reset()
	for thing in things.get_children():
		if thing is CoreObject:
			thing.reset()
	await steps(20)


## Holds the trigger with one kind stored, ready to use it.
func ready_with(kind: StringName, x: float, aim := Vector2.ZERO, units := 1.0, y := 0.0) -> void:
	await place(x, y)
	stored.add(kind, units)
	Input.action_press("absorb")
	stick(aim)
	await steps(3)


func power_up(kind: StringName, x: float, units := 1.0, y := 0.0) -> void:
	await place(x, y)
	stored.add(kind, units)
	stored.imbue()
	player.power_ups.begin()
	await steps(2)


## Puts an enemy somewhere, standing still and harmless but otherwise itself.
func put(foe: Enemy, x: float, calm := true) -> void:
	foe.reset()
	foe.global_position = Vector2(x, 0)
	foe.velocity = Vector2.ZERO
	foe.set_physics_process(true)
	if calm:
		rest(foe)
	await steps(2)


func rest(foe: Enemy) -> void:
	if foe is Stoker:
		foe._burn_out()
		foe._burnt = 60.0
	else:
		foe.tired_time = 60.0
		foe._go(Enemy.State.TIRED)


func park(foe: Enemy) -> void:
	foe.set_physics_process(false)
	foe.global_position = Vector2(-400 - foe.get_index() * 40, 0)


func find(type: Variant) -> Node:
	for node in room.get_children():
		if is_instance_of(node, type) and not node.is_queued_for_deletion():
			return node
	return null


func lost(foe: Enemy) -> float:
	return foe.max_health - foe.health


func _run() -> void:
	await process_frame
	power = player.power
	stored = player.stored
	var props := room.get_node("Props")
	for source: String in ["Fire", "Electric", "Frost", "Spores"]:
		props.get_node("Emitter" + source).set_physics_process(false)
	var burr: Burr = things.get_node("Burr1")
	var burr2: Burr = things.get_node("Burr2")
	var stoker: Stoker = things.get_node("Stoker1")
	for foe: Enemy in [burr, burr2, stoker]:
		park(foe)
	var health: Node = player.health
	var travel: Travel = player.travel
	var pool: Pool = props.get_node("Pool1")
	var basin: Pool = props.get_node("Pool2")

	# What mixes with what.
	var made := {}
	var four: Array[StringName] = [Elements.FIRE, Elements.ELECTRIC, Elements.FROST, Elements.SPORES]
	for a in four:
		for b in four:
			if a != b:
				stored.clear()
				stored.add(a, 1.0)
				stored.add(b, 1.0)
				made[stored.kind] = made.get(stored.kind, 0) + 1
	check("every pair of the four makes something, whichever comes first", made.size() == 6 and made.values().all(func(n: int) -> bool: return n == 2), str(made.keys()))
	var complete := true
	for kind in Elements.ALL:
		complete = complete and Elements.COLOURS.has(kind) and Elements.BRIGHT.has(kind) and Elements.ICONS.has(kind) and load("res://scripts/stored_icon.gd").PICTURES.has(kind)
	check("  and each has its colours and icon", complete)
	for source: String in ["Fire", "Electric", "Frost", "Spores"]:
		var emitter: Node2D = props.get_node("Emitter" + source)
		await place(emitter.position.x)
		emitter._timer = 0.0
		emitter.set_physics_process(true)
		await steps(2)
		emitter.set_physics_process(false)
		Input.action_press("absorb")
		stick(Vector2.UP)
		await steps(70)
		check("he can absorb %s" % source.to_lower(), stored.kind == StringName(source.to_lower()) and stored.amount == 1.0 and health.health == 5.0)

	# Where it comes from.
	for spot: Array in [
		["a live fire", -625, Vector2(1, -0.4).normalized(), Elements.FIRE], ["a waterfall", -405, Vector2.RIGHT, Elements.WATER],
		["shallow water", -300, Vector2.DOWN, Elements.WATER], ["the edge of a pool", 1258, Vector2(1, 1).normalized(), Elements.WATER],
		["spores in the air", -250, Vector2(1, -0.4).normalized(), Elements.SPORES], ["a power box", -130, Vector2(1, -0.4).normalized(), Elements.ELECTRIC],
		["a droid wreck", -80, Vector2(1, 0.4).normalized(), Elements.ELECTRIC]]:
		await place(spot[1])
		Input.action_press("absorb")
		stick(spot[2])
		await steps(150)
		check("he can absorb from %s" % spot[0], stored.kind == spot[3] and stored.amount == 3.0 and health.health == 5.0, "%s %.0f" % [stored.kind, stored.amount])
	check("  until a wreck runs out", props.get_node("OldWreck").charge <= 0.0)
	var vent: Node = props.get_node("Vent")
	await place(-500)
	vent._clock = vent.off_time
	await steps(20)
	check("a flame vent burns him", health.health == 4.0)
	vent._clock = 0.0
	await place(-500)
	vent._clock = vent.off_time
	Input.action_press("absorb")
	await steps(60)
	check("  unless he absorbs it", health.health == 5.0 and stored.kind == Elements.FIRE and stored.amount >= 1.0, "%.0f" % stored.amount)
	vent.set_physics_process(false)
	await place(560)
	await put(stoker, 620)
	stoker.struck(Vector2.RIGHT, 99.0)
	await steps(60)
	var wreck: Wreck = null
	for node in things.get_children():
		if node is Wreck:
			wreck = node
	check("a dead droid leaves a wreck", wreck != null and wreck.charge == 3.0 and not stoker._sprite.visible)
	if wreck:
		player.position = Vector2(wreck.position.x - 34.0, 0)
		Input.action_press("absorb")
		stick(Vector2(1, 0.4).normalized())
		await steps(60)
		check("  to absorb from", stored.kind == Elements.ELECTRIC and stored.amount >= 1.0)
		wreck.queue_free()
	park(stoker)

	# Fire.
	await ready_with(Elements.FIRE, 560, Vector2.ZERO, 2.0)
	await put(burr, 615)
	Input.action_press("core")
	await steps(60)
	var spent := 2.0 - stored.amount
	Input.action_release("core")
	await steps(12)
	check("fire is a stream that uses 1 a second", spent > 0.9 and spent < 1.1, "%.2f" % spent)
	check("  it burns a Burr", lost(burr) >= 4.0 and burr._burning > 0.0, "%.1f lost" % lost(burr))
	var left := stored.amount
	await steps(20)
	check("  and stops when he lets go", stored.amount == left)
	park(burr)
	await ready_with(Elements.FIRE, 560)
	await put(stoker, 615)
	Input.action_press("core")
	await steps(90)
	check("  it runs out, and a droid isn't set alight", stored.amount == 0.0 and lost(stoker) >= 3.0 and stoker._burning == 0.0, "%.1f lost" % lost(stoker))
	Input.action_release("core")
	await ready_with(Elements.FIRE, 560)
	await put(burr, 700)
	Input.action_press("core")
	await steps(50)
	check("  it only reaches so far", lost(burr) == 0.0)
	var thorns: Node = room.get_node("Blocks/Thorns")
	park(burr)
	await ready_with(Elements.ELECTRIC, 820)
	await tap("core", 20)
	await steps(50)
	check("electricity doesn't clear thorns", not thorns.gone)
	await ready_with(Elements.FIRE, 820)
	await tap("core", 10)
	await steps(70)
	check("fire does", thorns.gone)
	var brazier: Node = props.get_node("Brazier1")
	await ready_with(Elements.FIRE, 920)
	await tap("core", 12)
	check("fire lights a brazier", brazier.lit and brazier.lights().size() == 1)

	# Electricity.
	await ready_with(Elements.ELECTRIC, 560, Vector2.ZERO, 2.0)
	await put(stoker, 660)
	Input.action_press("core")
	await steps(60)
	Input.action_release("core")
	check("electricity hurts a droid more, and stuns it", lost(stoker) >= 4.5 and stoker._daze > 0.0, "%.1f lost" % lost(stoker))
	park(stoker)
	await ready_with(Elements.ELECTRIC, 1610)
	await tap("core", 10)
	var lift: Node2D = props.get_node("Lift")
	await steps(60)
	check("  and wakes a machine", lift.powered and lift.position.y < -25.0, "%.0f" % lift.position.y)

	# Frost.
	var high := lift.position.y
	await place(1620)
	props.get_node("Dynamo").left = 20.0
	await steps(40)
	room.add_child(ThrownShot.throw(lift.position + Vector2(28, 40), Vector2.UP, Elements.FROST))
	await steps(30)
	high = lift.position.y
	await steps(60)
	check("frost stops the lift where it is", lift.frozen > 0.0 and lift.position.y == high and high < -20.0, "%.0f" % high)
	props.get_node("Dynamo").reset()
	await ready_with(Elements.FROST, 560, Vector2.ZERO, 3.0)
	await put(burr, 640)
	await tap("core", 2)
	await steps(40)
	check("an ice block slows what it hits", burr._chill > 0.0 and burr.pace() < 0.5 and lost(burr) == 1.5 and burr.state != Enemy.State.FROZEN, "%.1f lost" % lost(burr))
	await tap("core", 2)
	await steps(30)
	check("  and a second freezes it solid", burr.state == Enemy.State.FROZEN)
	var stuck := burr.global_position.x
	await steps(100)
	check("  so it can't move", burr.state == Enemy.State.FROZEN and absf(burr.global_position.x - stuck) < 12.0)
	burr.struck(Vector2.RIGHT, 1.0)
	check("  until something hits it", burr.state != Enemy.State.FROZEN)
	park(burr)
	await ready_with(Elements.FROST, 560)
	await tap("core", 2)
	await steps(3)
	var ice: ThrownShot = find(ThrownShot)
	var fell := ice.velocity.y
	await steps(10)
	check("  it falls as it goes", is_instance_valid(ice) and ice.velocity.y > fell + 60.0)
	var crate: CoreObject = things.get_node("Crate1")
	await place(560)
	crate.linear_velocity = Vector2(0, -260)
	crate.sleeping = false
	await steps(12)
	Elements.strike(crate, Vector2.RIGHT, 1.0, Elements.FROST, true)
	await steps(4)
	var hung := crate.global_position.y
	await steps(60)
	check("  it holds a crate in mid-air", hung < -25.0 and absf(crate.global_position.y - hung) < 1.0, "%.0f" % hung)
	await steps(460)
	check("  for a while", crate.global_position.y > -12.0, "%.0f" % crate.global_position.y)

	# Spores.
	await ready_with(Elements.SPORES, 560, Vector2.ZERO, 3.0)
	await put(burr, 620)
	await put(stoker, 660)
	await tap("core", 2)
	await steps(4)
	check("spores are a cloud", find(SporeCloud) != null and find(SporeCloud).count() > 5)
	await steps(120)
	check("  that puts a Burr to sleep", burr.state == Enemy.State.ASLEEP and lost(burr) == 0.0)
	check("  but not a droid", stoker.state != Enemy.State.ASLEEP)
	burr.struck(Vector2.RIGHT, 1.0)
	check("  hitting it wakes it", burr.state != Enemy.State.ASLEEP)
	park(burr)
	park(stoker)
	await ready_with(Elements.SPORES, 560)
	await tap("core", 2)
	Input.action_release("absorb")
	await steps(70)
	var cloud: SporeCloud = find(SporeCloud)
	var drift := func() -> float:
		var sum := 0.0
		for spore in cloud._spores:
			sum += spore.at.x
		return sum / cloud.count()
	var was: float = drift.call()
	await tap("core", 3)
	await steps(30)
	check("  a core push blows them along", drift.call() > was + 30.0, "%.0f" % (drift.call() - was))
	was = drift.call()
	player.position.x = was - 60.0
	Input.action_press("core")
	await steps(20)
	stick(Vector2.LEFT)
	await steps(8)
	Input.action_release("core")
	await steps(30)
	check("  and a pull brings them back", drift.call() < was - 20.0, "%.0f" % (drift.call() - was))

	# Plasma.
	await ready_with(Elements.PLASMA, 560)
	await put(burr, 620)
	await put(burr2, 700)
	await tap("core", 2)
	await steps(14)
	check("plasma goes through one enemy to the next", lost(burr) >= 4.5 and lost(burr2) >= 4.5, "%.1f and %.1f" % [lost(burr), lost(burr2)])
	park(burr2)

	# Water.
	await ready_with(Elements.WATER, 560, Vector2.ZERO, 2.0)
	await put(burr, 620)
	burr._burning = 2.0
	Input.action_press("core")
	await steps(50)
	check("water pushes a Burr back and puts it out, without hurting it", burr.global_position.x > 660.0 and burr._burning == 0.0 and lost(burr) == 0.0, "%.0f" % burr.global_position.x)
	Input.action_release("core")
	park(burr)
	await ready_with(Elements.WATER, 560)
	await put(stoker, 640, false)
	stoker._go(Enemy.State.CHASE)
	await tap("core", 25)
	check("  it puts out a Stoker's furnace", stoker._burnt > 0.5)
	park(stoker)
	await place(920)
	brazier.lit = true
	stored.add(Elements.WATER, 1.0)
	Input.action_press("absorb")
	await steps(3)
	await tap("core", 20)
	check("  and a brazier", not brazier.lit)
	await ready_with(Elements.WATER, 1485, Vector2(1, 0.4).normalized(), 3.0)
	Input.action_press("core")
	await steps(178)
	Input.action_release("core")
	check("  and fills a dry basin", basin.level > 0.95, "%.2f" % basin.level)
	await place(1255)
	Input.action_press("absorb")
	stick(Vector2(1, 1).normalized())
	await steps(200)
	check("he can absorb water from a pool", stored.kind == Elements.WATER and stored.amount == 3.0)
	await place(1255)
	stored.add(Elements.PLASMA, 1.0)
	Input.action_press("absorb")
	stick(Vector2(1, 1).normalized())
	await steps(60)
	check("  without losing something better", stored.kind == Elements.PLASMA)

	# Smoke.
	await ready_with(Elements.SMOKE, 560)
	await put(burr, 690)
	await put(burr2, 715)
	await tap("core", 2)
	await steps(60)
	check("the bomb hurts everything near where it lands", lost(burr) >= 4.5 and lost(burr2) >= 4.5, "%.1f and %.1f" % [lost(burr), lost(burr2)])
	check("  and leaves the floor burning", find(BurningGround) != null)
	park(burr)
	park(burr2)
	await steps(260)
	check("  for a while", find(BurningGround) == null)

	# Storm.
	await ready_with(Elements.STORM, 560)
	await put(burr, 480)
	await put(burr2, 660)
	await put(stoker, 700)
	await tap("core", 2)
	await steps(40)
	var once := [lost(burr), lost(burr2), lost(stoker)]
	check("the storm strikes every enemy, droids harder", once == [1.5, 1.5, 2.5] or once == [1.5, 1.5, 2.0], str(once))
	await steps(60)
	check("  again and again", lost(burr) == 3.0)
	await steps(330)
	check("  then passes", find(Storm) == null)
	for foe: Enemy in [burr, burr2, stoker]:
		park(foe)

	# Flash.
	await ready_with(Elements.FLASH, 560)
	await put(burr, 640, false)
	burr._go(Enemy.State.CHASE)
	await put(stoker, 700, false)
	stoker._go(Enemy.State.CHASE)
	await tap("core", 2)
	await steps(32)
	check("the flash stuns both kinds of enemy", burr.state == Enemy.State.STAGGER and stoker.state == Enemy.State.STAGGER and burr._daze > 1.5, "%.1f s" % burr._daze)
	check("  without hurting them", lost(burr) == 0.0)
	await steps(110)
	check("  for over 2 seconds", burr.state == Enemy.State.STAGGER)
	await steps(60)
	check("  and then they come round", burr.state != Enemy.State.STAGGER)
	park(burr)
	park(stoker)

	# Growth.
	await ready_with(Elements.GROWTH, 560)
	await put(burr, 625, false)
	burr._go(Enemy.State.CHASE)
	await tap("core", 2)
	await steps(20)
	stuck = burr.global_position.x
	check("a seed roots an enemy to the spot", burr._rooted > 3.0)
	await steps(120)
	check("  so it can't come after him", absf(burr.global_position.x - stuck) < 2.0)
	park(burr)
	await ready_with(Elements.GROWTH, 1912, Vector2(0.3, 1).normalized())
	await tap("core", 2)
	await steps(50)
	var vine: Vine = find(Vine)
	check("on the floor it grows a vine", vine != null and vine.climbable() and vine.length > 90.0)
	if vine:
		Input.action_release("absorb")
		stick(Vector2.ZERO)
		await steps(4)
		player.position = Vector2(vine.position.x, 0)
		stick(Vector2.UP)
		await steps(50)
		check("  which he can climb", travel.mode == Travel.Mode.CLIMB and player.position.y < -50.0 and player.sprite.animation.begins_with("wallclimb"), "%.0f" % player.position.y)
		await steps(60)
		check("  and hold at the top", travel.mode == Travel.Mode.CLIMB and player.position.y > -vine.length - 20.0)
		stick(Vector2.RIGHT)
		await steps(2)
		await tap("jump", 12)
		await steps(8)
		stick(Vector2.ZERO)
		await steps(50)
		check("  and jump off, up to a ledge he couldn't reach", player.is_on_floor() and player.position.y < -120.0, str(player.position))
	await ready_with(Elements.GROWTH, 2160, Vector2.LEFT, 1.0, 70.0)
	await tap("core", 2)
	await steps(60)
	vine = find(Vine)
	check("from a wall it grows a bridge", vine != null and vine._bridge != null and vine._bridge.size.x > 80.0)
	if vine:
		Input.action_release("absorb")
		stick(Vector2.ZERO)
		await steps(2)
		player.position = Vector2(vine.position.x + 40.0, vine.position.y - 20.0)
		player.velocity = Vector2.ZERO
		await steps(40)
		check("  which he can stand on", player.is_on_floor() and absf(player.position.y - vine.position.y) < 2.0)

	# Power-ups. The trigger and X.
	var poses := true
	for kind in Elements.ALL:
		await place(560)
		player.armed = false
		stored.add(kind, 1.0)
		Input.action_press("absorb")
		await steps(2)
		await tap("attack", 2)
		await steps(8)
		if stored.weapon_kind != kind or stored.amount > 0.0 or player.armed != (kind in Elements.IN_WEAPON) or (player.sprite.material != null) == (kind in Elements.IN_WEAPON):
			poses = false
			print("      ", kind, " ", stored.weapon_kind, " armed ", player.armed)
	check("each kind becomes a power-up, in his weapon or on him", poses)

	# Ice armour.
	await power_up(Elements.FROST, 560)
	await put(burr, 585)
	player.take_hit(burr.global_position, 1.0, false, burr)
	await steps(2)
	check("ice armour takes a hit for him", health.health == 5.0 and player._knocked <= 0.0)
	check("  then shatters, and chills whoever is near", stored.weapon_kind == &"" and burr._chill > 0.0)
	await steps(40)
	player.take_hit(burr.global_position)
	check("  and only takes one", health.health == 4.0)
	park(burr)
	await power_up(Elements.FROST, 1240, 2.0)
	stick(Vector2.RIGHT)
	await steps(50)
	var dry: bool = player.position.y < 9.0 and player.position.x > 1290.0
	await steps(50)
	check("  he can walk across water in it", dry and player.position.x > 1420.0 and player.position.y < 9.0, str(player.position))

	# Storm armour.
	await power_up(Elements.STORM, 560)
	await put(stoker, 640)
	for i in 2:
		player.take_hit(stoker.global_position, 1.0, false, stoker)
		await steps(40)
	check("storm armour takes more than one, and zaps back", health.health == 5.0 and stored.weapon_kind == Elements.STORM and lost(stoker) == 6.0, "%.1f lost" % lost(stoker))
	player.take_hit(stoker.global_position, 1.0, false, stoker)
	check("  three in all", stored.weapon_kind == &"")
	check("  and lasts longer than ice", StoredEnergy.TIMES[Elements.STORM] > StoredEnergy.TIMES[Elements.FROST])
	park(stoker)

	# Drift.
	await place(600, -180)
	await steps(30)
	var quick := player.position.y
	await power_up(Elements.SPORES, 600)
	player.position = Vector2(600, -200)
	player.velocity = Vector2.ZERO
	await steps(50)
	check("drift lets him down slowly", player.velocity.y <= 60.0 and player.position.y < -130.0, "%.0f, or %.0f without" % [player.position.y, quick])

	# Free core speed.
	await power_up(Elements.FLASH, 475, 2.0)
	player.core_speed.refill()
	Input.action_press("core_speed")
	stick(Vector2.RIGHT)
	await steps(60)
	check("with the flash, core speed is free", player.core_speed.active and player.core_speed.share() == 1.0 and player.velocity.x > 220.0)
	await place(475)
	player.core_speed.refill()
	Input.action_press("core_speed")
	stick(Vector2.RIGHT)
	await steps(30)
	check("  and otherwise it isn't", player.core_speed.share() < 0.8)

	# Shadow.
	await power_up(Elements.SMOKE, 560)
	await put(burr, 640, false)
	burr.facing = -1
	await steps(60)
	check("in shadow, enemies don't see him", burr.state == Enemy.State.PROWL)
	burr._go(Enemy.State.CHASE)
	await steps(10)
	check("  and lose him if they were after him", burr.state == Enemy.State.PROWL)
	await put(burr, 582)
	player.melee._combo_timer = 0.0
	await tap("attack", 2)
	await steps(10)
	check("  his first hit does three times as much, and gives him away", lost(burr) == 3.0 and not player.unseen(), "%.1f lost" % lost(burr))
	park(burr)

	# Plasma in the stick.
	await power_up(Elements.PLASMA, 560)
	await put(burr, 622)
	player.armed = true
	player.melee._combo_timer = 0.0
	await tap("attack", 2)
	await steps(10)
	var longer := lost(burr) > 0.0
	await place(560)
	await put(burr, 622)
	player.melee._combo_timer = 0.0
	await tap("attack", 2)
	await steps(10)
	check("plasma makes his reach longer", longer and lost(burr) == 0.0)
	park(burr)
	await power_up(Elements.PLASMA, 560)
	var coal := Coal.fire(Vector2(620, -16), Vector2(-175, 0), 1.0)
	room.add_child(coal)
	await steps(6)
	player.melee._combo_timer = 0.0
	await tap("attack", 2)
	await steps(12)
	check("  and bats shots back", is_instance_valid(coal) and coal.his and health.health == 5.0)

	# Water on him.
	await power_up(Elements.WATER, 560)
	player.take_hit(Vector2(600, 0), 1.0, false, null, Elements.FIRE)
	check("with water, fire can't hurt him", health.health == 5.0 and stored.weapon_kind == Elements.WATER)
	await steps(40)
	player.take_hit(Vector2(600, 0))
	check("  but teeth can", health.health == 4.0)
	await place(1360, 30)
	await steps(70)
	check("in a pool he floats", travel.mode == Travel.Mode.SWIM and absf(player.position.y - 21.0) < 6.0, "%.0f" % player.position.y)
	stick(Vector2.DOWN)
	await steps(60)
	check("  and can dive", player.position.y > 55.0, "%.0f" % player.position.y)
	stick(Vector2.ZERO)
	await steps(150)
	player.position.x = 1428
	stick(Vector2.RIGHT)
	await tap("jump", 14)
	await steps(14)
	stick(Vector2.ZERO)
	await steps(40)
	check("  and get out at the edge", travel.mode == Travel.Mode.NONE and player.position.y < 1.0 and player.position.x > 1450.0, str(player.position))
	await place(1300, 40)
	stick(Vector2.RIGHT)
	await steps(30)
	var slow := player.position.x - 1300.0
	await power_up(Elements.WATER, 1300, 1.0, 40.0)
	player.position = Vector2(1300, 40)
	stick(Vector2.RIGHT)
	await steps(30)
	check("with the water power-up he swims far faster", player.position.x - 1300.0 > slow * 2.0, "%.0f against %.0f" % [player.position.x - 1300.0, slow])
	stick(Vector2.ZERO)
	player.position = Vector2(1360, 70)
	stick(Vector2.UP)
	var top := 0.0
	for i in 60:
		await physics_frame
		top = minf(top, player.position.y)
	check("  and leaps out", top < -20.0, "%.0f" % top)

	# The vine whip.
	await power_up(Elements.GROWTH, 560)
	await put(burr, 640)
	player.melee._combo_timer = 0.0
	await tap("attack", 2)
	await steps(10)
	check("the vine whip reaches much further", lost(burr) == 1.0, "%.1f lost" % lost(burr))
	park(burr)
	await power_up(Elements.GROWTH, 2105, 2.0)
	stick(Vector2.RIGHT)
	await tap("jump", 10)
	Input.action_press("attack")
	await steps(6)
	check("near a hook, X grabs it", travel.mode == Travel.Mode.SWING and player.sprite.animation.begins_with("vineswing"))
	var hook: Node2D = room.get_node("Props/Hook1")
	var far := 0.0
	var taut := true
	for i in 60:
		await physics_frame
		far = maxf(far, player.position.x)
		taut = taut and (player.position + Travel.GRIP).distance_to(hook.position) < 138.0
		if player.velocity.x > 100.0 and player.position.x > 2200.0:
			break
	check("  and he swings through under it", far > 2195.0 and taut, "%.0f" % far)
	var thrown := player.velocity
	Input.action_release("attack")
	await steps(3)
	check("  letting go throws him on", travel.mode == Travel.Mode.NONE and player.velocity.x > 90.0, "%s" % thrown)
	await power_up(Elements.GROWTH, 2105, 3.0)
	stick(Vector2.RIGHT)
	await tap("jump", 10)
	var crossed := false
	for i in 420:
		if travel.mode == Travel.Mode.NONE and player._air_time > 0.1 and not player.is_on_floor():
			Input.action_press("attack")
		elif travel.mode == Travel.Mode.SWING and player.velocity.y < 0.0 and player.velocity.x > 90.0 and player.position.x > travel.hook.position.x + 22.0:
			Input.action_release("attack")
		await physics_frame
		if player.is_on_floor() and player.position.x > 2470.0 and player.position.y < 2.0:
			crossed = true
			break
		if player.is_on_floor():
			break
	check("  from hook to hook he crosses the pit", crossed, str(player.position))
	await power_up(Elements.GROWTH, 2105, 2.0)
	stick(Vector2.RIGHT)
	await tap("jump", 10)
	Input.action_press("attack")
	await steps(8)
	player.take_hit(Vector2(2200, 0))
	await steps(2)
	check("  being hurt makes him let go", travel.mode == Travel.Mode.NONE)

	# The dark.
	await power_up(Elements.FIRE, 1040)
	check("fire in his stick lights the dark", player.power_ups.lights()[0][1] > 80.0)

	# Anything goes, with every kind of energy.
	for source: String in ["Fire", "Electric", "Frost", "Spores"]:
		props.get_node("Emitter" + source).set_physics_process(true)
	seed(9)
	for round_ in 10:
		await place([560.0, 1360.0, 1940.0, 2110.0][round_ % 4])
		await put(burr, player.position.x + 60, false)
		await put(stoker, player.position.x - 120, false)
		for i in 600:
			if i % 90 == 0 and not player.dead:
				room.hand_over(round_ + i / 90)
			if randf() < 0.16:
				Input.action_press(ACTIONS.pick_random())
			if randf() < 0.2:
				Input.action_release(ACTIONS.pick_random())
			await physics_frame
	for action in ACTIONS:
		Input.action_release(action)
	park(burr)
	park(stoker)
	for source: String in ["Fire", "Electric", "Frost", "Spores"]:
		props.get_node("Emitter" + source).set_physics_process(false)
	await steps(400)
	var settled: bool = player.is_on_floor() or travel.mode == Travel.Mode.SWIM
	check("random input leaves nothing stuck", not player.dead and settled and not power.busy(), str(player.position))
	var extra := 0
	for node in room.get_children():
		extra += int(node is ThrownShot or node is SporeCloud or node is Storm or node is EnergyShot or node is BurningGround)
	check("  and nothing lying about", extra == 0, str(extra))
	print("%d failed" % failures)
	quit(failures)
