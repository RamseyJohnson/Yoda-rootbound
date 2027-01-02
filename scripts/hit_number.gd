class_name HitNumber
extends Node2D
## Floats the power of a hit above something, for tuning.

var _text := ""
var _age := 0.0
var _colour := Color(1.0, 0.85, 0.45)
var _time := 0.6


static func pop(target: Node2D, power: float, height := 34.0) -> void:
	var number := HitNumber.new()
	number._text = String.num(power, 1).trim_suffix(".0")
	number.position = target.position + Vector2(-4, -height)
	number.z_index = 5
	target.add_sibling(number)


func _process(delta: float) -> void:
	_age += delta
	position.y -= 22.0 * delta
	if _age > _time:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_string(ThemeDB.fallback_font, Vector2.ZERO, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(_colour, 1.0 - _age / _time))


## A short word instead of a number.
static func say(over: Node2D, word: String, colour: Color) -> void:
	var number := HitNumber.new()
	number._text = word
	number._colour = colour
	number._time = 1.0
	number.position = over.position + Vector2(-word.length() * 2.8, -34.0)
	number.z_index = 25
	over.add_sibling(number)
