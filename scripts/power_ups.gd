class_name PowerUps
extends Node2D
## What the left trigger and X do with each kind of energy. How long is left is in StoredEnergy (`weapon_kind`, `weapon_left`).
## In his weapon:
## - Fire: hits burn, and it lights dark places.
## - Electricity: hits shock, and wake machines.
## - Plasma: longer reach, cuts sealed doors, and swings knock shots back.
## - Growth: a vine that lashes out further than he can reach, and grabs hooks to swing from.
## On him:
## - Frost: armour that takes one hit, then shatters and chills whatever is near. Water freezes under his feet.
## - Storm: armour that takes several, and zaps whatever hit him.
## - Spores: he falls slowly, and core pushes carry him further.
## - Water: he swims fast, skids far, and fire can't hurt him.
## - Smoke: enemies lose sight of him. His first hit does triple damage, and gives him away.
## - Flash: core speed costs nothing.

const STORM_HITS := 3
const AMBUSH := 3.0
const SHATTER := 62.0
const GUTTER := 1.4
const LASH := 92.0

var _hits_left := 0
var _age := 0.0
var _timer := 0.0
var _last := &""
## The whip: {from, to, age}
var _lash := {}
## Zaps from the storm armour: {to, life}
var _zaps: Array[Dictionary] = []
var _aura: ShaderMaterial

@onready var player: CharacterBody2D = get_parent()
@onready var stored: StoredEnergy = $"../StoredEnergy"


func _ready() -> void:
	z_index = 1
	add_to_group(&"lights")
	_aura = ShaderMaterial.new()
	_aura.shader = preload("res://shaders/aura.gdshader")


## Whether he has this one now.
func on(kind: StringName) -> bool:
	return stored.weapon_kind == kind


func lights() -> Array:
	var middle := player.global_position + Vector2(0, -16)
	if on(Elements.FIRE):
		return [[middle, 92.0 + sin(_age * 9.0) * 2.0]]
	return [[middle, 48.0 if on(Elements.ELECTRIC) or on(Elements.PLASMA) or on(Elements.STORM) else 24.0]]


## Called as one starts.
func begin() -> void:
	_hits_left = STORM_HITS if on(Elements.STORM) else 1


## He is hit. Returns true if it does nothing to him.
func blocks(by: Node2D, kind: StringName) -> bool:
	if on(Elements.WATER) and kind == Elements.FIRE:
		_burst(Elements.WATER, 10)
		return true
	if on(Elements.FROST):
		_shatter()
		stored.clear_weapon()
		return true
	if on(Elements.STORM):
		_hits_left -= 1
		_zap(by)
		if _hits_left <= 0:
			stored.clear_weapon()
		return true
	return false


func _shatter() -> void:
	_burst(Elements.FROST, 34)
	player.get_node("Camera").shake(3.0)
	for body in Elements.around(player, player.global_position + Vector2(0, -13), SHATTER):
		if body is Enemy:
			body.chill()


func _zap(by: Node2D) -> void:
	_burst(Elements.STORM, 16)
	player.get_node("Camera").shake(2.5)
	if not is_instance_valid(by) or not by is Enemy or by.global_position.distance_to(player.global_position) > 260.0:
		return
	_zaps.append({to = by.global_position + Vector2(0, -10), life = 0.25})
	Elements.strike(by, (by.global_position - player.global_position).normalized(), 2.0, Elements.STORM, false)
	by.stun(0.8)


func _burst(kind: StringName, count: int) -> void:
	for i in count:
		player.specks.add(player.global_position + Vector2(randf_range(-7, 7), randf_range(-26, -2)), Vector2.from_angle(randf() * TAU) * randf_range(40, 150), Elements.BRIGHT[kind] if i % 2 else Elements.COLOURS[kind], 0.5, 0.0, 3.0 if i % 4 == 0 else 2.0)


## How much harder his next hit is. Hitting from hiding gives him away.
func ambush() -> float:
	if not on(Elements.SMOKE):
		return 1.0
	_burst(Elements.SMOKE, 24)
	stored.clear_weapon()
	return AMBUSH


## The vine lashes out along a swing. Returns what it reaches, which the swing may have hit already.
func lash(way: Vector2) -> Array[Node2D]:
	var middle := player.global_position + Vector2(0, -14)
	var to := middle + way * LASH
	var found: Array[Node2D] = []
	# As thick as three lines, so it doesn't slip over small things.
	for off: float in [0.0, 7.0, -7.0]:
		var from := middle + way.orthogonal() * off
		var end := from + way * LASH
		var skip: Array[RID] = [player.get_rid()]
		for i in 6:
			var hit := player.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, end, 1 | 2 | 4, skip))
			if not hit:
				break
			if hit.collider.has_method(&"struck") and hit.collider not in found:
				found.append(hit.collider)
			if not (hit.collider is CharacterBody2D or hit.collider is RigidBody2D):
				if off == 0.0:
					to = hit.position
				break
			skip.append(hit.rid)
	_lash = {to = to - player.global_position, age = 0.0}
	return found


## How see-through and dark he is.
func tint() -> Color:
	if on(Elements.SMOKE):
		# Dark and see-through, with a pale edge so the person playing can still follow him.
		return Color(0.62, 0.62, 0.78, 0.62 + 0.08 * sin(_age * 5.0))
	return Color.WHITE


func _physics_process(delta: float) -> void:
	_age += delta
	if not _lash.is_empty():
		_lash.age += delta
		if _lash.age > 0.2:
			_lash = {}
	for zap in _zaps:
		zap.life -= delta
	_zaps = _zaps.filter(func(zap: Dictionary) -> bool: return zap.life > 0.0)
	var kind := stored.weapon_kind
	if kind == &"" and _last != &"" and _last not in Elements.IN_WEAPON and not player.dead:
		_burst(_last, 8)
	_last = kind
	var inside := kind != &"" and kind not in Elements.IN_WEAPON
	player.sprite.material = _aura if inside else null
	if inside:
		# It flickers as it runs out.
		var low := stored.weapon_left < GUTTER and int(stored.weapon_left * 12.0) % 2 == 0
		_aura.set_shader_parameter("colour", Elements.COLOURS[kind].lerp(Elements.BRIGHT[kind], 0.35))
		_aura.set_shader_parameter("strength", 0.25 if low else 0.95)
		_aura.set_shader_parameter("tint", 0.55 if kind == Elements.FROST else 0.85 if kind == Elements.SMOKE else 0.3)
		_specks(kind, delta)
	if on(Elements.FROST):
		_walk_on_water()
	queue_redraw()


## Ice forms under him as he comes down on water, and as he walks across it.
func _walk_on_water() -> void:
	for pool: Pool in get_tree().get_nodes_in_group(&"pools"):
		var above := pool.surface() - player.global_position.y
		if player.velocity.y >= 0.0 and above > -5.0 and above < 16.0:
			pool.freeze_at(player.global_position.x + player.velocity.x * 0.06, 34.0, 1.4)


func _specks(kind: StringName, delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	var body := player.global_position + Vector2(randf_range(-7, 7), randf_range(-26, -2))
	match kind:
		Elements.SPORES:
			_timer = 0.07
			player.specks.add(body, Vector2(randf_range(-12, 12), randf_range(-26, -4)), Elements.BRIGHT[kind] if randf() < 0.3 else Elements.COLOURS[kind], 0.9, 0.0, 2.0)
		Elements.WATER:
			_timer = 0.06
			player.specks.add(body, Vector2(randf_range(-10, 10), randf_range(20, 60)), Elements.BRIGHT[kind], 0.4, 0.0, 2.0)
		Elements.SMOKE:
			_timer = 0.03
			player.specks.add(body, Vector2(randf_range(-16, 16) - player.velocity.x * 0.1, randf_range(-34, -8)), Color(Elements.COLOURS[kind] if randf() < 0.6 else Elements.BRIGHT[kind], 0.6), 0.8, 0.0, 3.0)
		Elements.FLASH:
			_timer = 0.03
			if absf(player.velocity.x) > 60.0:
				player.specks.add(body, Vector2(-player.velocity.x * 0.12, 0), Elements.COLOURS[kind], 0.4, 0.0, 2.0)
			if player.core_speed.active and randf() < 0.3:
				player._leave_ghost(Color(1.0, 0.95, 0.55, 0.3))
		Elements.STORM:
			_timer = 0.05
			player.specks.add(body, Vector2.from_angle(randf() * TAU) * randf_range(20, 60), Elements.BRIGHT[kind], 0.25, 0.0, 1.0)
		_:
			_timer = 0.12
			player.specks.add(body, Vector2(randf_range(-6, 6), randf_range(4, 18)), Elements.BRIGHT[kind], 0.6, 0.0, 1.0)


func _draw() -> void:
	var low := stored.weapon_left < GUTTER and int(stored.weapon_left * 12.0) % 2 == 0
	if on(Elements.FROST) and not low:
		# Plates of ice that hang round him.
		for i in 5:
			var turn := TAU * i / 5.0 + _age * 0.9
			var at := Vector2(cos(turn) * 12.0, -14.0 + sin(turn) * 4.0 + (i % 3 - 1) * 7.0).round()
			if sin(turn) < -0.2:
				continue
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(3, 0), at + Vector2(0, 5), at + Vector2(-3, 0)]), Color(Elements.COLOURS[Elements.FROST], 0.75))
			draw_line(at + Vector2(0, -5), at + Vector2(-3, 0), Elements.BRIGHT[Elements.FROST], 1.0)
	elif on(Elements.STORM) and not low:
		# An arc for each hit it can still take.
		var beat := int(_age * 18.0)
		for i in _hits_left:
			var turn := _age * 2.6 + TAU * i / 3.0
			var from := Vector2(cos(turn) * 13.0, -14.0 + sin(turn) * 12.0)
			var to := Vector2(cos(turn + 1.3) * 13.0, -14.0 + sin(turn + 1.3) * 12.0)
			Storm.jagged(self, from, to, 3.0, beat + i * 31, 0.9, Elements.STORM, 0)
	for zap in _zaps:
		Storm.jagged(self, Vector2(0, -14), zap.to - player.global_position, 6.0, int(zap.life * 40.0), zap.life / 0.25, Elements.STORM)
	if player.travel.mode == Travel.Mode.SWING:
		var hook: Vector2 = player.travel.hook.global_position - player.global_position
		_vine(Travel.GRIP + (hook - Travel.GRIP).normalized() * 9.0, hook, 1.0, 1.5)
	elif not _lash.is_empty():
		# It snakes out fast, then back.
		var share := sin(minf(_lash.age / 0.2, 1.0) * PI)
		var start := Vector2(0, -14)
		_vine(start + (_lash.to - start).normalized() * 12.0, start + (_lash.to - start) * maxf(share, 0.15), 1.0, 7.0 * (1.0 - share) + 1.0)


func _vine(from: Vector2, to: Vector2, strength: float, sway: float) -> void:
	var count := maxi(int(from.distance_to(to) / 5.0), 2)
	var side := (to - from).normalized().orthogonal()
	var line := PackedVector2Array()
	for i in count + 1:
		var share := float(i) / count
		line.append(from.lerp(to, share) + side * sin(share * 9.0 + _age * 20.0) * sway * sin(share * PI))
	var green: Color = Elements.COLOURS[Elements.GROWTH]
	draw_polyline(line, Color(green.darkened(0.45), strength), 3.0)
	draw_polyline(line, Color(green, strength), 1.0)
	for i in range(2, count, 3):
		var flip := 1.0 if i % 2 else -1.0
		draw_line(line[i], line[i] + side * flip * 4.0, Elements.BRIGHT[Elements.GROWTH], 2.0)
