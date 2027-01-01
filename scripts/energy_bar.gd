extends Control
## The core energy bar. It grows longer as max_energy is upgraded.

const PIXELS_PER_POINT := 0.9
const FRAME := Color(0.78, 0.84, 0.8)
const EMPTY := Color(0.1, 0.14, 0.15)
const FULL := Color(0.42, 0.9, 0.82)
const SPENT := Color(0.85, 0.3, 0.26)

@export var energy: Node

var _shown := 1.0


func _process(delta: float) -> void:
	_shown = maxf(energy.share(), move_toward(_shown, energy.share(), delta * 0.6))
	queue_redraw()


func _draw() -> void:
	var width := roundf(energy.max_energy * PIXELS_PER_POINT)
	var refused: bool = energy.denied > 0.0 and int(energy.denied * 16.0) % 2 == 0
	var edge := SPENT if refused else FRAME
	# A small diamond at the left end.
	draw_colored_polygon(PackedVector2Array([Vector2(5, -1), Vector2(11, 5), Vector2(5, 11), Vector2(-1, 5)]), edge)
	draw_colored_polygon(PackedVector2Array([Vector2(5, 1), Vector2(9, 5), Vector2(5, 9), Vector2(1, 5)]), FULL if energy.share() > 0.1 else SPENT)
	draw_rect(Rect2(12, 2, width + 2, 6), edge)
	draw_rect(Rect2(13, 3, width, 4), EMPTY)
	draw_rect(Rect2(13, 3, roundf(width * _shown), 4), Color(0.9, 1.0, 0.97, 0.5))
	draw_rect(Rect2(13, 3, roundf(width * energy.share()), 4), FULL)
