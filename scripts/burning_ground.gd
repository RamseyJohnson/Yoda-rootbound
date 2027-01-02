class_name BurningGround
extends Node2D
## Flames left on the floor after the bomb. They burn enemies that stand in them, and water puts them out.

const LIFE := 4.0
const GAP := 0.5

var _flames: Array[Dictionary] = []
var _age := 0.0
var _next := {}


static func spread(on: Node2D, at: Vector2) -> void:
	var ground := BurningGround.new()
	ground.z_index = 3
	on.add_sibling(ground)
	var space := on.get_world_2d().direct_space_state
	for i in range(-5, 6):
		var from := at + Vector2(i * 9.0, -6.0)
		if space.intersect_ray(PhysicsRayQueryParameters2D.create(at, from, 1)):
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 46), 1))
		if hit and hit.normal.y < -0.5:
			ground._flames.append({at = hit.position, life = LIFE * randf_range(0.7, 1.0) * (1.0 - absf(i) * 0.05)})


func _ready() -> void:
	add_to_group(&"burning")
	add_to_group(&"lights")
	add_to_group(&"sources")


## Where it gives light, and how far.
func lights() -> Array:
	return [] if _flames.is_empty() else [[_flames[_flames.size() / 2].at + Vector2(0, -6), 60.0]]


func source_at(point: Vector2) -> StringName:
	for flame in _flames:
		if flame.at.distance_to(point + Vector2(0, 5)) < 10.0:
			return Elements.FIRE
	return &""


## Taking it uses it up.
func drunk(point: Vector2) -> void:
	douse(point + Vector2(0, 5), 26.0)


func douse(point: Vector2, radius: float) -> void:
	_flames = _flames.filter(func(flame: Dictionary) -> bool: return flame.at.distance_to(point) > radius)


func _physics_process(delta: float) -> void:
	_age += delta
	for flame in _flames:
		flame.life -= delta
	_flames = _flames.filter(func(flame: Dictionary) -> bool: return flame.life > 0.0)
	if _flames.is_empty():
		queue_free()
		return
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy.state == Enemy.State.DEAD or _next.get(enemy, 0.0) > _age:
			continue
		var body := Rect2(enemy.global_position - Vector2(enemy.body_size.x / 2.0, enemy.body_size.y), enemy.body_size).grow(3.0)
		for flame in _flames:
			if body.has_point(flame.at + Vector2(0, -3)):
				_next[enemy] = _age + GAP
				Elements.strike(enemy, Vector2.UP, 0.5, Elements.FIRE, false)
				break
	queue_redraw()


func _draw() -> void:
	for part in 3:
		for i in _flames.size():
			var flame: Dictionary = _flames[i]
			var tall: float = (7.0 + 5.0 * absf(sin(_age * 9.0 + i * 1.7))) * minf(flame.life, 1.0) * [1.0, 0.7, 0.4][part]
			var wide: float = [5.0, 3.5, 2.0][part]
			var tip := sin(_age * 11.0 + i * 2.1) * 2.0
			draw_colored_polygon(PackedVector2Array([flame.at + Vector2(-wide, 1), flame.at + Vector2(tip, -tall - 2.0), flame.at + Vector2(wide, 1)]), [Color(0.86, 0.26, 0.08), Elements.COLOURS[Elements.FIRE], Elements.BRIGHT[Elements.FIRE]][part])
