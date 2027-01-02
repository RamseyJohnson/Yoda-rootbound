class_name EnergyStream
extends Node2D
## The three that come out for as long as he holds the button: flame, electricity and water.
## It belongs to CorePower, which calls `feed` every physics frame that it is on.

const FIRE_REACH := 92.0
const BOLT_REACH := 135.0
const WATER_SPEED := 300.0
const WATER_GRAVITY := 420.0
## Damage each time, and how long between times for each thing it is on.
const POWER := {Elements.FIRE: 1.0, Elements.ELECTRIC: 1.0, Elements.WATER: 0.0}
const GAP := {Elements.FIRE: 0.32, Elements.ELECTRIC: 0.32, Elements.WATER: 0.3}

var player: CharacterBody2D
var _puffs: Array[Dictionary] = []
var _next := {}
var _clock := 0.0
## The bolt he is holding: where it starts and ends, and how long ago.
var _bolt_from := Vector2.ZERO
var _bolt_to := Vector2.ZERO
var _bolt_left := 0.0
var _specks: Specks


func _ready() -> void:
	top_level = true
	z_index = 3
	add_to_group(&"lights")
	_specks = Specks.new()
	add_child(_specks)


func lights() -> Array:
	var found := []
	for i in range(0, _puffs.size(), 9):
		if _puffs[i].kind == Elements.FIRE:
			found.append([_puffs[i].at, 42.0])
	if _bolt_left > 0.0:
		found.append([_bolt_to, 40.0])
	return found


## `ends` is where flame is being drawn in to, if it is.
func feed(from: Vector2, way: Vector2, kind: StringName, delta: float, ends := Vector2.INF) -> void:
	match kind:
		Elements.FIRE:
			for i in 3:
				_puffs.append({at = from + way * randf_range(0, 5), velocity = way.rotated(randf_range(-0.13, 0.13)) * randf_range(250, 350), age = 0.0, life = randf_range(0.28, 0.46), size = randf_range(0.8, 1.25), kind = kind, ends = ends})
			if ends != Vector2.INF:
				return
			for turn: float in [-0.17, -0.06, 0.06, 0.17]:
				_along(from, from + way.rotated(turn) * FIRE_REACH, way, kind)
		Elements.ELECTRIC:
			_bolt_from = from
			_bolt_to = _along(from, from + way * BOLT_REACH, way, kind)
			_bolt_left = 0.06
			if randf() < 0.5:
				_specks.add(_bolt_to, Vector2.from_angle(randf() * TAU) * randf_range(30, 120), Elements.BRIGHT[kind], 0.3, 0.0, 2.0)
		Elements.WATER:
			for i in 3:
				_puffs.append({at = from + way * randf_range(0, 5), velocity = way.rotated(randf_range(-0.05, 0.05)) * randf_range(0.93, 1.06) * WATER_SPEED, age = 0.0, life = 1.1, size = randf_range(0.8, 1.2), kind = kind})
			_pour(from, way, delta)


## Affects everything along a line until a wall stops it, and returns where that is.
func _along(from: Vector2, to: Vector2, way: Vector2, kind: StringName) -> Vector2:
	var skip: Array[RID] = [player.get_rid()]
	for i in 6:
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, 1 | 2 | 4, skip))
		if not hit:
			return to
		touch(hit.collider, way, kind)
		# Electricity stops at the first thing it meets. Flame washes over enemies.
		if kind == Elements.ELECTRIC or not (hit.collider is CharacterBody2D or hit.collider is RigidBody2D):
			return hit.position
		skip.append(hit.rid)
	return to


## What it does to one thing, at most once every so often.
func touch(body: Node2D, way: Vector2, kind: StringName) -> void:
	if _next.get(body, 0.0) > _clock:
		return
	_next[body] = _clock + GAP[kind]
	if body is RigidBody2D and not body.has_method(&"energised"):
		return
	if body.has_method(&"interrupt"):
		body.interrupt()
	Elements.strike(body, way, POWER[kind], kind, false)


## Water falls as it goes. It pushes things, puts out fires and fills pools.
func _pour(from: Vector2, way: Vector2, delta: float) -> void:
	var at := from
	var speed := way * WATER_SPEED
	var skip: Array[RID] = [player.get_rid()]
	for i in 26:
		speed.y += WATER_GRAVITY * 0.035
		var next := at + speed * 0.035
		for fire in get_tree().get_nodes_in_group(&"burning"):
			fire.douse(next, 16.0)
		for pool in get_tree().get_nodes_in_group(&"pools"):
			if pool.in_basin(next):
				pool.pour(delta)
				return
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(at, next, 1 | 2 | 4, skip))
		if hit:
			touch(hit.collider, way, Elements.WATER)
			if hit.collider.has_method(&"washed"):
				hit.collider.washed(way, delta)
				skip.append(hit.rid)
			elif hit.collider is CoreObject:
				if not hit.collider.freeze:
					hit.collider.sleeping = false
					hit.collider.linear_velocity = hit.collider.linear_velocity.move_toward(way * 150.0 / sqrt(hit.collider.weight), 900.0 * delta)
				return
			else:
				return
		at = next


func _physics_process(delta: float) -> void:
	_clock += delta
	_bolt_left = maxf(_bolt_left - delta, 0.0)
	if _clock > 30.0 and _puffs.is_empty() and _bolt_left == 0.0:
		_clock = 0.0
		_next.clear()
	var space := get_world_2d().direct_space_state
	for puff in _puffs:
		puff.age += delta
		if puff.kind == Elements.FIRE:
			puff.velocity = puff.velocity * exp(-3.6 * delta) + Vector2(0, -150.0 * delta)
			if puff.ends != Vector2.INF:
				# Into his hand.
				puff.velocity = (puff.ends - puff.at).normalized() * 300.0
				if puff.at.distance_to(puff.ends) < 7.0:
					puff.age = 99.0
		else:
			puff.velocity.y += WATER_GRAVITY * delta
		var step: Vector2 = puff.velocity * delta
		var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(puff.at, puff.at + step, 1, [player.get_rid()]))
		if hit:
			if puff.kind == Elements.FIRE:
				# It licks along whatever it meets.
				puff.velocity = puff.velocity.slide(hit.normal) * 0.7 + hit.normal * 12.0
			else:
				for i in 2:
					_specks.add(hit.position, (hit.normal + Vector2.from_angle(randf() * TAU) * 0.8) * randf_range(20, 80), Elements.BRIGHT[Elements.WATER], 0.3, 0.0, 2.0)
				puff.age = 99.0
		else:
			puff.at += step
	_puffs = _puffs.filter(func(puff: Dictionary) -> bool: return puff.age < puff.life)
	queue_redraw()


func _draw() -> void:
	# Each colour is drawn for the whole stream before the next, so it reads as one shape and not as separate balls.
	for part in 4:
		for puff in _puffs:
			var share: float = puff.age / puff.life
			if puff.kind == Elements.FIRE:
				var wide: float = lerpf(2.0, 9.0, sqrt(share)) * puff.size
				if share > 0.72:
					# The ends of it turn to smoke.
					if part == 0:
						draw_circle(puff.at, wide * (1.2 - share) * 1.9, Color(0.3, 0.22, 0.22, 0.5))
					continue
				draw_circle(puff.at, wide * (1.0 - share * 0.35) * [1.0, 0.78, 0.55, 0.28][part], [Color(0.78, 0.2, 0.06), Color(0.98, 0.42, 0.1), Color(1.0, 0.72, 0.22), Color(1.0, 0.95, 0.7)][part] if part < 3 or share < 0.4 else Color(1.0, 0.8, 0.3))
			elif part < 3:
				draw_circle(puff.at, (2.2 + minf(puff.age * 4.0, 1.4)) * puff.size * [1.25, 0.9, 0.4][part], [Color(0.13, 0.32, 0.72), Elements.COLOURS[Elements.WATER], Elements.BRIGHT[Elements.WATER]][part])
	if _bolt_left > 0.0:
		var beat := int(_clock * 28.0)
		Storm.jagged(self, _bolt_from, _bolt_to, 3.5, beat, 1.0, Elements.ELECTRIC, 2)
		Storm.jagged(self, _bolt_from, _bolt_to, 6.5, beat * 7 + 3, 0.6, Elements.ELECTRIC, 2)
		draw_circle(_bolt_from, 3.0, Elements.BRIGHT[Elements.ELECTRIC])
		draw_circle(_bolt_to, 3.0 + beat % 2, Color(Elements.BRIGHT[Elements.ELECTRIC], 0.9))
