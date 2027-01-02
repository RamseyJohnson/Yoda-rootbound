class_name DangerZone
extends Node2D
## Shows how far a red attack will reach. The inside fills up as it builds, and it goes off when the two meet.

var radius := 90.0
var colour := Color.RED
## 0 to 1.
var built := 0.0
## Above 0 while the blast itself spreads and fades.
var blast := 0.0


func go_off() -> void:
	blast = 1.0


func _process(delta: float) -> void:
	if blast > 0.0:
		blast -= delta / 0.45
		if blast <= 0.0:
			queue_free()
	queue_redraw()


func _draw() -> void:
	if blast > 0.0:
		var spread := radius * (1.0 - pow(blast, 3.0) * 0.7)
		draw_circle(Vector2.ZERO, spread, Color(1.0, 0.45, 0.25, blast * 0.4))
		draw_arc(Vector2.ZERO, spread, 0.0, TAU, 72, Color(1.0, 0.85, 0.7, blast), 3.0)
		return
	draw_circle(Vector2.ZERO, radius, Color(colour, 0.07))
	draw_circle(Vector2.ZERO, radius * built, Color(colour, 0.13))
	# A broken edge, so it can't be taken for one of his own core rings.
	var pulse := 0.6 + 0.3 * sin(built * built * 60.0)
	for i in 24:
		var from := TAU * i / 24.0 + built * 0.6
		draw_arc(Vector2.ZERO, radius, from, from + TAU / 40.0, 4, Color(colour, pulse), 1.5)
