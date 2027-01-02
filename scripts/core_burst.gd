class_name CoreBurst
extends Node2D
## The shockwave of a core push. In open air it travels out from his hands.
## Against a surface it spreads along it and kicks up chips. `direction` is the way he is thrown.

const COLOR := Color(0.82, 0.85, 0.85)

var direction := Vector2.UP
var against_surface := false
## Spreads out to both sides of him at once.
var outward := false
## How big it is, compared with usual.
var share := 1.0
var _age := 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= _lifetime():
		queue_free()
	queue_redraw()


func _lifetime() -> float:
	return 0.38 if against_surface or outward else 0.28


func _draw() -> void:
	var t := minf(_age / _lifetime(), 1.0)
	var spread := 1.0 - (1.0 - t) * (1.0 - t)
	var color := Color(COLOR, 1.0 - t)
	if outward:
		for side: float in [0.0, PI]:
			for i in 3:
				var wave := spread - i * 0.17
				if wave > 0.0:
					draw_arc(Vector2.ZERO, lerpf(10.0, 84.0, wave) * share, side - 0.85, side + 0.85, 24, Color(color, color.a * (1.0 - i * 0.28)), 2.0 if i == 0 else 1.0)
			for i in 5:
				var way := Vector2.from_angle(side + (i - 2) * 0.3)
				draw_line(way * (16.0 + 62.0 * spread) * share, way * (22.0 + 70.0 * spread) * share, color, 1.0)
		return
	draw_set_transform(Vector2.ZERO, Vector2.UP.angle_to(direction), Vector2(share, share))
	if against_surface:
		_ring(lerpf(6.0, 46.0, spread), lerpf(3.0, 7.0, spread), color, 3.0 if t < 0.3 else 2.0)
		_ring(lerpf(3.0, 26.0, spread), lerpf(2.0, 5.0, spread), Color(0.96, 0.97, 0.97, 1.0 - t), 1.0)
		# Chips thrown up from the surface.
		for i in 8:
			var side := (i - 3.5) / 3.5
			var lift := sin(t * PI) * (10.0 + 8.0 * absf(sin(i * 2.4)))
			draw_rect(Rect2((Vector2(side * lerpf(6.0, 38.0, spread), -lift)).round(), Vector2(2, 2)), color)
		return
	for i in 3:
		var travel := spread - i * 0.16
		if travel > 0.0:
			_ring(lerpf(4.0, 26.0, travel), lerpf(2.0, 7.0, travel), Color(color, color.a * (1.0 - i * 0.25)), 2.0 if i == 0 else 1.0, travel * 52.0)
	for i in 5:
		var x := (i - 2) * 5.0
		var start := Vector2(x * (1.0 + spread), 8.0 + spread * (50.0 - absf(x)))
		draw_line(start, start + Vector2(x * 0.15, 6.0 * (1.0 - t) + 1.0), color, 1.0)


func _ring(width: float, height: float, color: Color, thickness: float, drop := 0.0) -> void:
	var points := PackedVector2Array()
	for i in 33:
		var angle := TAU * i / 32.0
		points.append(Vector2(cos(angle) * width, sin(angle) * height + drop))
	draw_polyline(points, color, thickness)
