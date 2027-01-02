extends Node2D
## Fires slow shots of one kind of energy, for trying things out.

@export var kind := &"electric"
@export var aim := Vector2.DOWN
@export var interval := 1.6
@export var shot_speed := 110.0

var _timer := 0.5


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = interval
		var shot := Coal.fire(position + aim * 13.0, aim * shot_speed, 1.0)
		shot.kind = kind
		add_sibling(shot)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, aim.angle())
	draw_rect(Rect2(-10, -9, 18, 18), Color(0.26, 0.32, 0.4))
	draw_rect(Rect2(8, -4, 5, 8), Elements.COLOURS[kind].darkened(0.3))
	for i in 3:
		draw_rect(Rect2(-7 + i * 5, -7, 2, 14), Color(0.4, 0.5, 0.58))
