class_name IcePatch
extends "res://scripts/block.gd"
## Ice on top of water, which he can stand on. Heat melts it.

var left := 1.0


func energised(kind: StringName) -> void:
	if kind in Elements.HOT:
		left = minf(left, 0.15)


func _physics_process(delta: float) -> void:
	left -= delta
	if left <= 0.0:
		queue_free()
	elif left < 1.0:
		queue_redraw()


func _draw() -> void:
	var share := clampf(left * 2.5, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Elements.COLOURS[Elements.FROST], 0.85 * share))
	draw_rect(Rect2(0, 0, size.x, 2), Color(Elements.BRIGHT[Elements.FROST], share))
	for x in range(5, int(size.x) - 2, 11):
		draw_line(Vector2(x, size.y), Vector2(x + 3, 2), Color(1, 1, 1, 0.5 * share), 1.0)
