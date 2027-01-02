@tool
extends StaticBody2D
## A stone bowl. Heat lights it, and it stays lit until water puts it out. Its position is the middle of its foot.

## Whether it starts alight.
@export var burning := false

var lit := false
var _age := 0.0


func _ready() -> void:
	# On the enemies' layer, so he walks past it but shots meet it.
	lit = burning
	collision_layer = 2
	collision_mask = 0
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(14, 22)
	shape.position = Vector2(0, -11)
	add_child(shape)
	if not Engine.is_editor_hint():
		add_to_group(&"lights")
		add_to_group(&"sources")


func energised(kind: StringName) -> void:
	if kind in Elements.HOT:
		lit = true
	elif kind == Elements.WATER:
		lit = false
	queue_redraw()


## So his weapon can reach it.
func struck(_direction: Vector2, _power: float) -> void:
	pass


func lights() -> Array:
	return [[global_position + Vector2(0, -24), 84.0]] if lit else []


func source_at(point: Vector2) -> StringName:
	return Elements.FIRE if lit and Rect2(global_position + Vector2(-8, -34), Vector2(16, 20)).has_point(point) else &""


func drunk(_point: Vector2) -> void:
	pass


func reset() -> void:
	lit = burning
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if lit:
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-2, -14, 4, 14), Color(0.33, 0.36, 0.38))
	draw_rect(Rect2(-5, -2, 10, 2), Color(0.4, 0.44, 0.45))
	draw_rect(Rect2(-7, -18, 14, 4), Color(0.45, 0.49, 0.5))
	draw_rect(Rect2(-5, -14, 10, 2), Color(0.33, 0.36, 0.38))
	if lit:
		for part in 3:
			for i in 3:
				var x := (i - 1) * 4.0
				var tall: float = (9.0 + 4.0 * absf(sin(_age * 8.0 + i * 2.0)) - absf(x) * 0.7) * [1.0, 0.7, 0.4][part]
				draw_colored_polygon(PackedVector2Array([Vector2(x - 3.5 + part, -17), Vector2(x + sin(_age * 9.0 + i) * 1.5, -18 - tall), Vector2(x + 3.5 - part, -17)]), [Color(0.86, 0.26, 0.08), Elements.COLOURS[Elements.FIRE], Elements.BRIGHT[Elements.FIRE]][part])
