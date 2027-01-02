@tool
extends AnimatableBody2D
## Goes back and forth while it has power. Frost holds it still for a while. Its position is the top left corner.

@export var size := Vector2(56, 10)
@export var travel := Vector2(0, -100)
@export var speed := 42.0

const FROZEN_TIME := 7.0

var powered := false
var frozen := 0.0
var _home := Vector2.ZERO
var _along := 0.0
var _way := 1.0


func _ready() -> void:
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = size
	shape.position = size / 2.0
	add_child(shape)
	_home = position


func energised(kind: StringName) -> void:
	if kind == Elements.FROST:
		frozen = FROZEN_TIME
	elif kind in Elements.HOT:
		frozen = 0.0


func reset() -> void:
	frozen = 0.0
	_along = 0.0
	_way = 1.0
	position = _home


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	frozen = maxf(frozen - delta, 0.0)
	if powered and frozen == 0.0:
		_along += _way * speed * delta / travel.length()
		if _along >= 1.0 or _along <= 0.0:
			_along = clampf(_along, 0.0, 1.0)
			_way = -_way
		position = _home + travel * _along
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.27, 0.31, 0.37))
	draw_rect(Rect2(0, 0, size.x, 2), Color(0.5, 0.57, 0.64))
	for x in range(6, int(size.x) - 4, 12):
		draw_rect(Rect2(x, 5, 6, 2), Elements.COLOURS[Elements.ELECTRIC] if powered and frozen == 0.0 else Color(0.17, 0.2, 0.25))
	if frozen > 0.0 and (frozen > 1.2 or int(frozen * 12.0) % 2 == 0):
		draw_rect(Rect2(Vector2(-2, -2), size + Vector2(4, 4)), Color(Elements.COLOURS[Elements.FROST], 0.5))
		for x in range(2, int(size.x), 9):
			draw_line(Vector2(x, size.y + 1), Vector2(x, size.y + 4 + x % 4), Elements.BRIGHT[Elements.FROST], 2.0)
