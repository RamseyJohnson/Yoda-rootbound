@tool
class_name VineHook
extends Node2D
## Something for the vine to grab and swing from.

## Lights up while he could reach it.
var near := false


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group(&"hooks")


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-1, -14, 3, 9), Color(0.4, 0.3, 0.2))
	draw_arc(Vector2.ZERO, 5.0, 0.0, TAU, 20, Color(0.55, 0.42, 0.28), 2.0)
	if near:
		draw_arc(Vector2.ZERO, 8.0, 0.0, TAU, 24, Color(Elements.BRIGHT[Elements.GROWTH], 0.9), 1.0)
