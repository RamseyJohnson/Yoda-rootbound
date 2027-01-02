@tool
extends "res://scripts/block.gd"
## A cracked floor. Only a fully charged down smash breaks it. Anything less opens the cracks a little.

const STONE := Color(0.3, 0.29, 0.27)
const TOP := Color(0.62, 0.56, 0.42)
const CRACK := Color(0.1, 0.11, 0.11)

var broken := false
var _shaken := 0.0
var _cracks := 0
var _chunks: Array[Dictionary] = []


## `strength` is 0 to 1, where 1 is a full charge.
func smashed(strength: float) -> void:
	if broken:
		return
	if strength < 0.999:
		_shaken = 0.25
		_cracks = mini(_cracks + 1, 2)
		return
	broken = true
	_shape.set_deferred(&"disabled", true)
	for x in range(0, int(size.x), 6):
		for y in range(0, int(size.y), 6):
			_chunks.append({at = Vector2(x + 3, y + 3), speed = Vector2((x - size.x / 2.0) * randf_range(1.0, 3.5), randf_range(-130, 30)), size = randf_range(3.0, 6.0), turn = randf() * TAU, spin = randf_range(-9, 9), age = 0.0})


func reset() -> void:
	broken = false
	_cracks = 0
	_chunks.clear()
	_shape.set_deferred(&"disabled", false)
	queue_redraw()


func _process(delta: float) -> void:
	if _shaken <= 0.0 and _chunks.is_empty():
		return
	_shaken = maxf(_shaken - delta, 0.0)
	for chunk in _chunks:
		chunk.age += delta
		chunk.speed.y += 700.0 * delta
		chunk.at += chunk.speed * delta
		chunk.turn += chunk.spin * delta
	_chunks = _chunks.filter(func(chunk: Dictionary) -> bool: return chunk.age < 1.1)
	queue_redraw()


func _draw() -> void:
	for chunk in _chunks:
		draw_set_transform(chunk.at, chunk.turn)
		draw_rect(Rect2(-Vector2.ONE * chunk.size / 2.0, Vector2.ONE * chunk.size), Color(STONE.lightened(0.15), clampf((1.1 - chunk.age) * 3.0, 0.0, 1.0)))
	if broken:
		return
	draw_set_transform(Vector2(sin(_shaken * 90.0) * 1.5 if _shaken > 0.0 else 0.0, 0.0))
	draw_rect(Rect2(Vector2.ZERO, size), STONE)
	draw_rect(Rect2(0, 0, size.x, 2), TOP)
	# Cracks from top to bottom, more of them once it has been hit.
	var gap: int = [14, 9, 6][_cracks]
	for x in range(gap / 2, int(size.x), gap):
		var from := Vector2(x, 0)
		var bend := Vector2(x + (3 if (x / gap) % 2 else -3), size.y * 0.5)
		draw_line(from, bend, CRACK, 1.0)
		draw_line(bend, Vector2(x + (-2 if (x / gap) % 2 else 2), size.y), CRACK, 1.0)
