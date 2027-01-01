extends Control
## The core speed stamina bar. It grows longer as max_stamina is upgraded.

const PIXELS_PER_SECOND := 50.0
const HEIGHT := 6.0
const FRAME := Color(0.78, 0.84, 0.8)
const EMPTY := Color(0.1, 0.14, 0.15)
const FULL := Color(0.98, 0.88, 0.22)
const RESTING := Color(0.74, 0.66, 0.24)
const SPENT := Color(0.72, 0.28, 0.24)

@export var core_speed: Node

var _shown := 1.0


func _process(delta: float) -> void:
	# The pale trail behind the bar catches up with it, so spending is easy to see.
	_shown = maxf(core_speed.share(), move_toward(_shown, core_speed.share(), delta * 0.6))
	queue_redraw()


func _draw() -> void:
	var width := roundf(core_speed.max_stamina * PIXELS_PER_SECOND)
	# A small glowing core at the left end.
	var color := FULL
	if core_speed.exhausted:
		color = SPENT if Time.get_ticks_msec() / 120 % 2 == 0 else SPENT.lightened(0.25)
	elif not core_speed.active and core_speed.share() < 1.0:
		color = RESTING
	draw_circle(Vector2(5, 5), 5.0, FRAME)
	draw_circle(Vector2(5, 5), 4.0, EMPTY)
	draw_circle(Vector2(5, 5), 3.0 if core_speed.active else 2.0, color)
	draw_rect(Rect2(12, 2, width + 2, HEIGHT), FRAME)
	draw_rect(Rect2(13, 3, width, HEIGHT - 2), EMPTY)
	draw_rect(Rect2(13, 3, roundf(width * _shown), HEIGHT - 2), Color(1.0, 0.95, 0.82, 0.55))
	draw_rect(Rect2(13, 3, roundf(width * core_speed.share()), HEIGHT - 2), color)
	if core_speed.exhausted:
		# Where it has to refill to before he can use it again.
		draw_rect(Rect2(13 + roundf(width * core_speed.restart_share), 1, 1, HEIGHT + 2), FRAME)
