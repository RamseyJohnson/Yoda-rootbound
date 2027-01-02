class_name ThrownShot
extends Node2D
## What he throws in an arc: ice blocks, the smoke and spore bomb, the flash, and seeds.
## - Frost chills, then freezes, what it hits. It holds loose things in place, and freezes the top of water.
## - Smoke goes up like napalm, and leaves the floor burning.
## - The flash goes off when it lands, or after a moment, and stuns every enemy that it lights up.
## - Growth roots an enemy to the spot. From a floor or ceiling it grows a vine to climb, and from a wall a bridge.

const GRAVITY := 620.0
const SPEEDS := {Elements.FROST: 330.0, Elements.SMOKE: 270.0, Elements.FLASH: 260.0, Elements.GROWTH: 310.0}
const SIZE := 5.0
const ICE_POWER := 1.5
const BOMB_POWER := 3.0
const BOMB_RADIUS := 46.0
const FLASH_RADIUS := 95.0
const FLASH_STUN := 2.6
const FUSE := 0.45

var kind := Elements.FROST
var velocity := Vector2.ZERO
var _age := 0.0
var _specks: Specks
var _trail := 0.0


## `mark` is something to land on, if there is anything near where he aims.
static func throw(from: Vector2, way: Vector2, which: StringName, mark := Vector2.INF) -> ThrownShot:
	var shot := ThrownShot.new()
	shot.kind = which
	shot.position = from
	# Aimed level, it starts slightly upwards.
	shot.velocity = way * SPEEDS[which] + Vector2(0, -50.0 * absf(way.x))
	if mark != Vector2.INF:
		var time := maxf(from.distance_to(mark) / SPEEDS[which], 0.05)
		shot.velocity = (mark - from) / time - Vector2(0, GRAVITY * time * 0.5)
	shot.z_index = 2
	return shot


func _ready() -> void:
	_specks = Specks.new()
	add_child(_specks)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > 4.0:
		queue_free()
		return
	if kind == Elements.FLASH and _age > FUSE:
		_land({})
		return
	velocity.y += GRAVITY * delta
	var step := velocity * delta
	var player: CollisionObject2D = get_tree().get_first_node_in_group(&"player")
	var ray := PhysicsRayQueryParameters2D.create(global_position, global_position + step + velocity.normalized() * SIZE * 0.6, 1 | 2 | 4, [player.get_rid()] if player else [])
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if hit:
		_land(hit)
		return
	global_position += step
	for pool in get_tree().get_nodes_in_group(&"pools"):
		if pool.has(global_position):
			pool.splash(global_position.x, 8)
			if kind == Elements.FROST:
				pool.freeze_at(global_position.x, 44.0, 9.0)
				_break_up(Vector2.UP)
				return
			velocity *= exp(-6.0 * delta)
	_trail -= delta
	if _trail <= 0.0:
		_trail = 0.03
		_specks.add(global_position + Vector2(randf_range(-2, 2), randf_range(-2, 2)), -velocity * 0.06, Color(Elements.COLOURS[kind], 0.8), 0.35, 0.0, 2.0 if randf() < 0.4 else 1.0)
	queue_redraw()


func _land(hit: Dictionary) -> void:
	var at: Vector2 = hit.position if hit else global_position
	var out: Vector2 = hit.normal if hit else Vector2.UP
	var player: Node2D = get_tree().get_first_node_in_group(&"player")
	match kind:
		Elements.FROST:
			Elements.strike(hit.collider, velocity.normalized(), ICE_POWER, kind, true)
			_break_up(out)
			return
		Elements.SMOKE:
			_explode(at + out * 4.0)
			player.get_node("Camera").shake(5.0)
		Elements.FLASH:
			var flash := Blast.go(self, at + out * 3.0, FLASH_RADIUS, kind, 30)
			flash.plain = true
			flash.time = 0.4
			for body in Elements.around(self, at + out * 6.0, FLASH_RADIUS):
				if body is Enemy:
					body.stun(FLASH_STUN)
			player.get_node("Camera").shake(2.0)
		Elements.GROWTH:
			if hit.collider.has_method(&"feel"):
				Elements.strike(hit.collider, velocity.normalized(), 1.0, kind, false)
				Blast.go(self, at, 8.0, kind)
			elif hit.collider is StaticBody2D or hit.collider is AnimatableBody2D:
				Vine.grow(self, at, out)
			else:
				Blast.go(self, at, 8.0, kind)
	queue_free()


func _explode(at: Vector2) -> void:
	var blast := Blast.go(self, at, BOMB_RADIUS, Elements.FIRE, 46)
	blast.time = 0.3
	for body in Elements.around(self, at, BOMB_RADIUS):
		var away := (body.global_position + Vector2(0, -6) - at).normalized()
		if body is CoreObject:
			body.core_thrown(away * 320.0 + Vector2(0, -120), get_tree().get_first_node_in_group(&"player"))
		else:
			Elements.strike(body, away, BOMB_POWER, kind, true)
	BurningGround.spread(self, at)


func _break_up(out: Vector2) -> void:
	remove_child(_specks)
	add_sibling(_specks)
	for i in 16:
		_specks.add(global_position, (out + Vector2.from_angle(randf() * TAU) * 0.9) * randf_range(30, 120), Elements.BRIGHT[kind] if i % 2 else Elements.COLOURS[kind], 0.5, 0.0, 3.0 if i % 4 == 0 else 2.0)
	get_tree().create_timer(0.7).timeout.connect(_specks.queue_free)
	queue_free()


func _draw() -> void:
	match kind:
		Elements.FROST:
			EnergyShot.draw_ice(self, SIZE, _age * 9.0)
		Elements.SMOKE:
			# A dark canister with a hot seam.
			draw_circle(Vector2.ZERO, SIZE, Color(0.2, 0.18, 0.2))
			draw_circle(Vector2(-1, -1), SIZE * 0.55, Elements.COLOURS[kind])
			draw_line(Vector2.from_angle(_age * 12.0) * SIZE, -Vector2.from_angle(_age * 12.0) * SIZE, Elements.COLOURS[Elements.FIRE], 1.0)
		Elements.FLASH:
			draw_circle(Vector2.ZERO, 4.0, Color(0.5, 0.42, 0.24))
			draw_circle(Vector2(-1, -1), 2.0, Elements.COLOURS[kind])
		Elements.GROWTH:
			draw_circle(Vector2.ZERO, 3.5, Color(0.36, 0.25, 0.16))
			draw_line(Vector2.ZERO, Vector2.from_angle(_age * 10.0) * 6.0, Elements.BRIGHT[kind], 2.0)
