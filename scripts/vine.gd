class_name Vine
extends Node2D
## Grown from a seed. From a floor or ceiling it is a vine he can climb, and from a wall it is a bridge he can stand on.
## It withers after a while, and burns at once.

const LONGEST := 104.0
const GROW_TIME := 0.45
const LIFE := 14.0
const REACH := 9.0

var way := Vector2.UP
var length := 0.0
var _age := 0.0
var _bridge: StaticBody2D


static func grow(on: Node2D, at: Vector2, out: Vector2) -> Vine:
	var vine := Vine.new()
	# Level, or straight up or down.
	vine.way = Vector2(signf(out.x), 0) if absf(out.x) > 0.7 else Vector2(0, signf(out.y))
	vine.position = at.round()
	vine.z_index = -1
	var ray := PhysicsRayQueryParameters2D.create(at + vine.way * 2.0, at + vine.way * LONGEST, 1)
	var player: CollisionObject2D = on.get_tree().get_first_node_in_group(&"player")
	if player:
		ray.exclude = [player.get_rid()]
	var hit := on.get_world_2d().direct_space_state.intersect_ray(ray)
	vine.length = at.distance_to(hit.position) if hit else LONGEST
	on.add_sibling(vine)
	return vine


func _ready() -> void:
	add_to_group(&"vines")
	if way.x != 0.0:
		_bridge = StaticBody2D.new()
		_bridge.set_script(preload("res://scripts/block.gd"))
		_bridge.visible = false
		_bridge.one_way = true
		add_child(_bridge)


func climbable() -> bool:
	return way.x == 0.0 and _age < LIFE


## The stretch he can hold on to, as the heights of its top and bottom.
func top() -> float:
	return global_position.y - (_grown() if way.y < 0.0 else 0.0)


func bottom() -> float:
	return global_position.y + (_grown() if way.y > 0.0 else 0.0)


func within_reach(point: Vector2) -> bool:
	return climbable() and absf(point.x - global_position.x) < REACH and point.y > top() - 2.0 and point.y < bottom() + 4.0


func energised(kind: StringName) -> void:
	if kind in Elements.HOT:
		_age = maxf(_age, LIFE)


func _grown() -> float:
	return length * minf(_age / GROW_TIME, 1.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if _bridge and _age < LIFE:
		var long := maxf(_grown(), 2.0)
		if _bridge.size.x != long:
			_bridge.size = Vector2(long, 5)
			_bridge.position = Vector2(0.0 if way.x > 0.0 else -long, 0.0)
	elif _bridge:
		_bridge.queue_free()
		_bridge = null
	if _age > LIFE + 0.6:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var fading := clampf((LIFE + 0.6 - _age) / 0.6, 0.0, 1.0)
	# It shakes before it goes.
	var tremble := float(int(_age * 20.0) % 2) if _age > LIFE - 1.5 else 0.0
	var green: Color = Elements.COLOURS[Elements.GROWTH].lerp(Color(0.5, 0.4, 0.2), clampf((_age - LIFE + 2.0) / 2.0, 0.0, 1.0))
	var long := _grown()
	var side := Vector2(-way.y, way.x)
	var base := Vector2(0, 2) if way.x != 0.0 else Vector2.ZERO
	for strand in 2:
		var line := PackedVector2Array()
		var steps := maxi(int(long / 4.0), 2)
		for i in steps + 1:
			var along := long * i / steps
			line.append(base + way * along + side * (sin(along * 0.16 + strand * PI) * 2.0 + tremble))
		draw_polyline(line, Color(green.darkened(0.35 if strand == 0 else 0.1), fading), 2.0)
	for i in int(long / 9.0):
		var along := 5.0 + i * 9.0
		var flip := 1.0 if i % 2 else -1.0
		var leaf := base + way * along + side * flip * 3.0
		draw_colored_polygon(PackedVector2Array([leaf, leaf + side * flip * 4.0 + way * 3.0, leaf + side * flip * 6.0, leaf + side * flip * 3.0 - way * 2.0]), Color(Elements.BRIGHT[Elements.GROWTH].lerp(green, 0.4), fading))
