class_name CoreBurst
extends Node2D
## The shockwave left behind by a core jump.

const LIFETIME := 0.28
const COLOR := Color(1.0, 0.78, 0.36)

var direction := Vector2.UP
var _age := 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t := _age / LIFETIME
	var spread := 1.0 - (1.0 - t) * (1.0 - t)
	var color := Color(COLOR, 1.0 - t)
	# A flat ring, square to the launch.
	var ring := PackedVector2Array()
	for i in 25:
		var angle := TAU * i / 24.0
		ring.append(Vector2(cos(angle) * lerpf(4.0, 24.0, spread), sin(angle) * lerpf(2.0, 6.0, spread)))
	draw_set_transform(Vector2.ZERO, Vector2.UP.angle_to(direction))
	draw_polyline(ring, color, 2.0 if t < 0.4 else 1.0)
	# Sparks thrown the opposite way.
	for i in 5:
		var x := (i - 2) * 5.0
		var start := Vector2(x * (1.0 + spread), 6.0 + spread * (20.0 - absf(x)))
		draw_line(start, start + Vector2(x * 0.15, 5.0 * (1.0 - t) + 1.0), color, 1.0)
