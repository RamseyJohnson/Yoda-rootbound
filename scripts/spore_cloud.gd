class_name SporeCloud
extends Node2D
## Floating spores. Three or so send a living thing to sleep. Machines ignore them.
## They drift, and the core blows them about: see `stir`.

const LIFE := 7.0
const EACH := 0.34

var _spores: Array[Dictionary] = []
var _age := 0.0


static func puff(on: Node2D, from: Vector2, way: Vector2, count := 9) -> SporeCloud:
	var cloud := SporeCloud.new()
	cloud.z_index = 3
	for i in count:
		cloud._spores.append({at = from, velocity = way.rotated(randf_range(-0.38, 0.38)) * randf_range(70.0, 190.0), life = LIFE * randf_range(0.7, 1.0), beat = randf() * TAU})
	on.add_sibling(cloud)
	return cloud


func _ready() -> void:
	add_to_group(&"drifting")


func count() -> int:
	return _spores.size()


## Blows those inside a cone. `push` is the way they go, or zero for straight away from the centre.
func stir(centre: Vector2, cone: Vector2, half_angle: float, reach: float, push: Vector2, speed: float) -> void:
	for spore in _spores:
		var away: Vector2 = spore.at - centre
		if away.length() > reach or (cone != Vector2.ZERO and away.length() > 14.0 and absf(cone.angle_to(away)) > half_angle):
			continue
		spore.velocity = (push if push != Vector2.ZERO else away.normalized()) * speed * randf_range(0.7, 1.1)
		spore.life = maxf(spore.life, 3.0)


func _physics_process(delta: float) -> void:
	_age += delta
	var space := get_world_2d().direct_space_state
	var point := PhysicsPointQueryParameters2D.new()
	point.collision_mask = 1
	var player: CollisionObject2D = get_tree().get_first_node_in_group(&"player")
	if player:
		point.exclude = [player.get_rid()]
	for spore in _spores:
		spore.life -= delta
		spore.velocity = spore.velocity * exp(-2.2 * delta) + Vector2(cos(_age * 1.3 + spore.beat) * 14.0, sin(_age * 2.1 + spore.beat) * 16.0 - 1.0) * delta * 2.2
		var next: Vector2 = spore.at + spore.velocity * delta
		point.position = next
		if space.intersect_point(point, 1).is_empty():
			spore.at = next
		else:
			spore.velocity *= -0.4
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not enemy.living or enemy.state == Enemy.State.DEAD:
			continue
		var body := Rect2(enemy.global_position - Vector2(enemy.body_size.x / 2.0, enemy.body_size.y), enemy.body_size).grow(6.0)
		for spore in _spores:
			if spore.life > 0.0 and body.has_point(spore.at) and enemy.drowse(EACH):
				spore.life = 0.0
	_spores = _spores.filter(func(spore: Dictionary) -> bool: return spore.life > 0.0)
	if _spores.is_empty():
		queue_free()
	queue_redraw()


func _draw() -> void:
	for spore in _spores:
		var glow := minf(spore.life, 1.0)
		var at: Vector2 = spore.at.round()
		draw_circle(at, 4.0, Color(Elements.COLOURS[Elements.SPORES], 0.22 * glow))
		draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), Color(Elements.COLOURS[Elements.SPORES], glow))
		draw_rect(Rect2(at, Vector2(1, 1)), Color(Elements.BRIGHT[Elements.SPORES], glow))
