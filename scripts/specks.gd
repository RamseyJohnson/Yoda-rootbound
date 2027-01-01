class_name Specks
extends Node2D
## Small square specks that drift and fade away. Used for core speed's trail and for dust.
## They live in the world, so they stay behind when he moves.

var _specks: Array[Dictionary] = []


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO


## `height` is how far above the floor it starts. Higher specks fade sooner, so a trail tapers at the end.
func add(point: Vector2, velocity: Vector2, color: Color, life: float, height := 0.0, size := 2.0) -> void:
	life *= lerpf(1.0, 0.45, clampf(height / 16.0, 0.0, 1.0)) * randf_range(0.7, 1.1)
	_specks.append({point = point, velocity = velocity, color = color, life = life, age = 0.0, size = size})


func count() -> int:
	return _specks.size()


func _process(delta: float) -> void:
	if _specks.is_empty():
		return
	for speck in _specks:
		speck.age += delta
		speck.velocity = speck.velocity * exp(-3.0 * delta) + Vector2(0.0, -14.0 * delta)
		speck.point += speck.velocity * delta
	_specks = _specks.filter(func(speck: Dictionary) -> bool: return speck.age < speck.life)
	queue_redraw()


func _draw() -> void:
	for speck in _specks:
		var left: float = 1.0 - speck.age / speck.life
		var size: float = speck.size if left > 0.55 else 1.0
		draw_rect(Rect2(speck.point.round(), Vector2(size, size)), Color(speck.color, speck.color.a * left))
