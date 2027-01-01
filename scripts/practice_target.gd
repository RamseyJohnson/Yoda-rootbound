extends CharacterBody2D
## Hovers in place, gets knocked away by the core push, then drifts back.

@export var pull := 5.0
@export var drag := 2.2

var pushes := 0
var _home := Vector2.ZERO
var _flash := 0.0
var _outline := 0.0
var held := false
var _air: CoreWarble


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
	_air = CoreWarble.around(self, 16.0)


func core_pushed(direction: Vector2, speed: float) -> void:
	velocity = direction * speed
	pushes += 1
	_flash = 0.3


func core_outline(strength: float) -> void:
	_outline = strength


func core_hold(_by: PhysicsBody2D) -> void:
	held = true
	velocity = Vector2(0.0, -60.0)


func core_drop() -> void:
	held = false


func core_thrown(new_velocity: Vector2, _by: PhysicsBody2D) -> void:
	held = false
	core_pushed(new_velocity.normalized(), new_velocity.length() * 0.8)


func core_hurt(power: float, _direction: Vector2) -> void:
	_flash = 0.3
	HitNumber.pop(self, power, 14.0)


func struck(direction: Vector2, power: float) -> void:
	core_pushed(direction, 110.0 + 50.0 * power)
	HitNumber.pop(self, power, 14.0)


func reset() -> void:
	global_position = _home
	velocity = Vector2.ZERO


func _physics_process(delta: float) -> void:
	if held:
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * delta))
	else:
		velocity += (_home - global_position) * pull * delta
	velocity *= exp(-drag * delta)
	move_and_slide()
	_air.show_for(held or velocity.length() > 90.0, delta)
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var body := Color(1.0, 0.9, 0.7) if _flash > 0.0 else Color(0.5, 0.36, 0.42)
	if _outline > 0.0:
		draw_circle(Vector2.ZERO, 9.0, Color(1, 1, 1, _outline * 0.75))
	draw_circle(Vector2.ZERO, 8.0, body)
	draw_circle(Vector2.ZERO, 5.0, Color(0.3, 0.22, 0.28))
	draw_circle(Vector2.ZERO, 2.0, body)
