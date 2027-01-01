extends StaticBody2D
## Hangs in the air to be hit or bounced on.

var hits := 0
var _flash := 0.0
var _kick := Vector2.ZERO


func _ready() -> void:
	# On its own layer, so Shades passes through it.
	collision_layer = 2
	collision_mask = 0
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	(shape.shape as CircleShape2D).radius = 8.0
	add_child(shape)


func struck(direction: Vector2, power: float) -> void:
	hits += 1
	_flash = 0.12
	_kick = direction * 5.0
	HitNumber.pop(self, power, 14.0)


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_kick = _kick.lerp(Vector2.ZERO, 1.0 - exp(-12.0 * delta))
	queue_redraw()


func _draw() -> void:
	draw_circle(_kick.round(), 8.0, Color(1.0, 0.97, 0.88) if _flash > 0.0 else Color(0.3, 0.56, 0.52))
	draw_circle(_kick.round(), 5.0, Color(0.52, 0.8, 0.7))
