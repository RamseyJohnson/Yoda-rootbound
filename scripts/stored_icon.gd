extends Control
## Shows the energy he has stored: what kind, how many shots are left, and round the edge, how long he has to use them.

const MIDDLE := Vector2(13, 13)
const RADIUS := 12.0
const DARK := Color(0.1, 0.14, 0.15, 0.92)
const FRAME := Color(0.3, 0.38, 0.38)
const COLOURS := {&"fire": Color(1.0, 0.56, 0.18)}
## Rows of a small flame: x, y and width.
const FLAME := [[7, 0, 1], [6, 1, 2], [6, 2, 3], [5, 3, 4], [4, 4, 6], [3, 5, 7], [2, 6, 9], [2, 7, 9], [2, 8, 9], [2, 9, 9], [3, 10, 7], [4, 11, 5]]
const HEART := [[6, 6, 1], [5, 7, 3], [5, 8, 3], [4, 9, 5], [5, 10, 3], [5, 11, 3]]

var stored: StoredEnergy
var _pop := 0.0
var _last := 0.0


func _process(delta: float) -> void:
	_pop = move_toward(_pop, 0.0, delta * 5.0)
	if stored.amount > _last + 0.01:
		_pop = 1.0
	_last = stored.amount
	queue_redraw()


func _draw() -> void:
	if stored.amount <= 0.0:
		return
	var colour: Color = COLOURS.get(stored.kind, Color.WHITE)
	# It blinks when it is about to go.
	if stored.time_left < 1.3 and int(stored.time_left * 9.0) % 2 == 0:
		colour = colour.darkened(0.45)
	if stored.flash > 0.0:
		colour = Color.WHITE
	draw_circle(MIDDLE, RADIUS + 1.0 + _pop * 2.0, Color.WHITE if stored.flash > 0.0 else DARK)
	draw_arc(MIDDLE, RADIUS, 0.0, TAU, 40, FRAME, 2.0)
	draw_arc(MIDDLE, RADIUS, -PI / 2.0, -PI / 2.0 + TAU * stored.share(), 40, Color.WHITE.lerp(colour, 0.55), 2.0)
	for row in FLAME:
		draw_rect(Rect2(MIDDLE + Vector2(row[0] - 7, row[1] - 6), Vector2(row[2], 1)), colour)
	for row in HEART:
		draw_rect(Rect2(MIDDLE + Vector2(row[0] - 7, row[1] - 6), Vector2(row[2], 1)), colour.lightened(0.6))
	for i in int(stored.limit):
		var at := Vector2(MIDDLE.x - 9.5 + i * 7.0, 29.0)
		draw_rect(Rect2(at, Vector2(5, 4)), DARK)
		if stored.amount > i + 0.01:
			draw_rect(Rect2(at + Vector2(1, 1), Vector2(3.0 * minf(stored.amount - i, 1.0), 2)), colour)
