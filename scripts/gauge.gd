extends Control
## The health and gimer bars. The core bars have their own scripts.

enum Kind { HEALTH, GIMER }

@export var kind := Kind.HEALTH
var player: CharacterBody2D

const FRAME := Color(0.78, 0.84, 0.8)
const EMPTY := Color(0.1, 0.14, 0.15)
const RED := Color(0.9, 0.24, 0.24)
const GREEN := Color(0.42, 0.8, 0.34)
const WARN := Color(0.85, 0.3, 0.26)
const POINT := 17.0
const GIMER_PIXELS := 0.7

var _shown := 1.0


func _process(delta: float) -> void:
	var source: Node = player.health if kind == Kind.HEALTH else player.gimer
	_shown = maxf(source.share(), move_toward(_shown, source.share(), delta * 0.6))
	queue_redraw()


func _draw() -> void:
	if kind == Kind.HEALTH:
		_draw_health()
	else:
		_draw_gimer()


func _draw_health() -> void:
	var health: Node = player.health
	var width: float = health.max_health * POINT
	var edge := Color.WHITE if health.flash > 0.0 else FRAME
	# A small heart.
	for row in [[1, 1, 3], [6, 1, 3], [0, 2, 10], [0, 3, 10], [0, 4, 10], [1, 5, 8], [2, 6, 6], [3, 7, 4], [4, 8, 2]]:
		draw_rect(Rect2(row[0], row[1], row[2], 1), RED)
	draw_rect(Rect2(12, 1, width + 2, 8), edge)
	draw_rect(Rect2(13, 2, width, 6), EMPTY)
	draw_rect(Rect2(13, 2, roundf(width * _shown), 6), Color(1.0, 0.85, 0.8, 0.6))
	draw_rect(Rect2(13, 2, roundf(width * health.share()), 6), RED)
	for i in range(1, int(health.max_health)):
		draw_rect(Rect2(12 + i * POINT, 2, 1, 6), EMPTY)


func _draw_gimer() -> void:
	var gimer: Node = player.gimer
	var width: float = roundf(gimer.max_gimer * GIMER_PIXELS)
	var refused: bool = gimer.denied > 0.0 and int(gimer.denied * 16.0) % 2 == 0
	var edge := WARN if refused else FRAME
	var tint := GREEN
	if gimer.full():
		# It glows gently when he can heal.
		tint = GREEN.lightened(0.18 + 0.14 * sin(Time.get_ticks_msec() / 260.0))
	# A small leaf.
	for row in [[6, 0, 3], [4, 1, 5], [2, 2, 7], [1, 3, 8], [1, 4, 7], [1, 5, 6], [1, 6, 5], [0, 7, 3], [0, 8, 1]]:
		draw_rect(Rect2(row[0], row[1], row[2], 1), tint)
	draw_line(Vector2(1, 8), Vector2(7, 2), GREEN.darkened(0.45), 1.0)
	draw_rect(Rect2(12, 2, width + 2, 6), edge)
	draw_rect(Rect2(13, 3, width, 4), EMPTY)
	draw_rect(Rect2(13, 3, roundf(width * _shown), 4), Color(0.9, 1.0, 0.85, 0.5))
	# While he bites, the gauge drains ahead of the heal.
	draw_rect(Rect2(13, 3, roundf(width * gimer.share()), 4), tint)
	if gimer.bitten > 0.0:
		draw_rect(Rect2(13, 3, roundf(width * gimer.bite_share()), 4), Color(0.95, 1.0, 0.9))
