extends CharacterBody2D
## Hovers in place, gets knocked away by the core push, then drifts back.

@export var pull := 5.0
@export var drag := 2.2

var pushes := 0
var _home := Vector2.ZERO
var _flash := 0.0


func _ready() -> void:
	_home = global_position
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	# On its own layer, so Shades passes through it and cannot push off it.
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	(shape.shape as CircleShape2D).radius = 8.0
	add_child(shape)


func core_pushed(direction: Vector2, speed: float) -> void:
	velocity = direction * speed
	pushes += 1
	_flash = 0.3


func struck(direction: Vector2, power: float) -> void:
	core_pushed(direction, 110.0 + 50.0 * power)
	HitNumber.pop(self, power, 14.0)


func reset() -> void:
	global_position = _home
	velocity = Vector2.ZERO


func _physics_process(delta: float) -> void:
	velocity += (_home - global_position) * pull * delta
	velocity *= exp(-drag * delta)
	move_and_slide()
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var body := Color(1.0, 0.9, 0.7) if _flash > 0.0 else Color(0.5, 0.36, 0.42)
	draw_circle(Vector2.ZERO, 8.0, body)
	draw_circle(Vector2.ZERO, 5.0, Color(0.3, 0.22, 0.28))
	draw_circle(Vector2.ZERO, 2.0, body)
