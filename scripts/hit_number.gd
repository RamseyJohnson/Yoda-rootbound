class_name HitNumber
extends Node2D
## Floats the power of a hit above something, for tuning.

var _text := ""
var _age := 0.0


static func pop(target: Node2D, power: float, height := 34.0) -> void:
	var number := HitNumber.new()
	number._text = String.num(power, 1).trim_suffix(".0")
	number.position = target.position + Vector2(-4, -height)
	number.z_index = 5
	target.add_sibling(number)


func _process(delta: float) -> void:
	_age += delta
	position.y -= 22.0 * delta
	if _age > 0.6:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_string(ThemeDB.fallback_font, Vector2.ZERO, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.85, 0.45, 1.0 - _age / 0.6))
