@tool
extends StaticBody2D
## A machine that electricity wakes up for a while. Whatever it is joined to has a `powered` property.
## Its position is the middle of its foot.

@export var runs: Node2D
@export var run_time := 9.0

var left := 0.0
var _age := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(20, 24)
	shape.position = Vector2(0, -12)
	add_child(shape)
	if not Engine.is_editor_hint():
		add_to_group(&"machines")


func energised(kind: StringName) -> void:
	if kind in Elements.SHOCKING:
		left = run_time


## So his weapon can reach it.
func struck(_direction: Vector2, _power: float) -> void:
	pass


func reset() -> void:
	left = 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	left = maxf(left - delta, 0.0)
	_age += delta * (1.0 if left > 0.0 else 0.0)
	if runs:
		runs.powered = left > 0.0
	queue_redraw()


func _draw() -> void:
	var on := left > 0.0 and (left > 1.5 or int(left * 10.0) % 2 == 0)
	draw_rect(Rect2(-10, -18, 20, 18), Color(0.25, 0.29, 0.34))
	draw_rect(Rect2(-10, -18, 20, 2), Color(0.42, 0.48, 0.54))
	draw_rect(Rect2(-3, -24, 6, 6), Color(0.35, 0.4, 0.46))
	draw_circle(Vector2(0, -9), 6.0, Color(0.13, 0.16, 0.2))
	for i in 3:
		var turn := _age * 9.0 + TAU * i / 3.0
		draw_line(Vector2(0, -9), Vector2(0, -9) + Vector2.from_angle(turn) * 5.0, Elements.BRIGHT[Elements.ELECTRIC] if on else Color(0.4, 0.45, 0.5), 2.0)
	draw_rect(Rect2(-2, -23, 4, 3), Elements.COLOURS[Elements.ELECTRIC] if on else Color(0.18, 0.22, 0.26))
