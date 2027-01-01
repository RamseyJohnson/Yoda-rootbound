extends StaticBody2D
## A post to hit. It wobbles and counts.

var hits := 0
var last_power := 0.0
var _tilt := 0.0
var _spin := 0.0
var _flash := 0.0
var _outline := 0.0


func _ready() -> void:
	# On its own layer, so Shades can walk past it and cannot push off it.
	collision_layer = 2
	collision_mask = 0
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	(shape.shape as RectangleShape2D).size = Vector2(10, 30)
	shape.position = Vector2(0, -15)
	add_child(shape)


func struck(direction: Vector2, power: float) -> void:
	hits += 1
	last_power = power
	HitNumber.pop(self, power)
	_spin = direction.x * (6.0 + 2.5 * power)
	_flash = 0.1


func core_hurt(power: float, direction: Vector2) -> void:
	struck(direction, power)


func core_outline(strength: float) -> void:
	_outline = strength


func core_pushed(direction: Vector2, _speed: float) -> void:
	_spin = direction.x * 9.0


func _physics_process(delta: float) -> void:
	_spin += (-_tilt * 260.0 - _spin * 7.0) * delta
	_tilt += _spin * delta
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, _tilt)
	var wood := Color(1.0, 0.95, 0.85) if _flash > 0.0 else Color(0.5, 0.4, 0.32)
	if _outline > 0.0:
		draw_rect(Rect2(-3, -30, 6, 30), Color(1, 1, 1, _outline * 0.75))
		draw_rect(Rect2(-7, -29, 14, 16), Color(1, 1, 1, _outline * 0.75))
	draw_rect(Rect2(-2, -30, 4, 30), wood)
	draw_rect(Rect2(-6, -28, 12, 14), wood.lightened(0.15))
	draw_rect(Rect2(-6, -22, 12, 2), Color(0.36, 0.28, 0.24))
