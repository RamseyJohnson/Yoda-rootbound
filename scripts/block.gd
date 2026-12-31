@tool
extends StaticBody2D
## A solid rectangle. Its position is the top left corner. Change `size` in the Inspector.

@export var size := Vector2(64, 16):
	set(value):
		size = value
		_rebuild()
## Lets him jump up through it and land on top.
@export var one_way := false:
	set(value):
		one_way = value
		_rebuild()

var _shape: CollisionShape2D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		_shape.shape = RectangleShape2D.new()
		add_child(_shape)
	(_shape.shape as RectangleShape2D).size = size
	_shape.position = size / 2.0
	_shape.one_way_collision = one_way
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.17, 0.27, 0.27))
	draw_rect(Rect2(0, 0, size.x, 2), Color(0.42, 0.62, 0.52))
	# Marks every 16 pixels make speed easy to see.
	for x in range(16, int(size.x), 16):
		draw_rect(Rect2(x, 2, 1, 3), Color(0.3, 0.44, 0.4))
