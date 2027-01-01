extends RigidBody2D
## A light box for trying out the core push.

const SIZE := 14.0

var _home := Vector2.ZERO


func _ready() -> void:
	_home = global_position
	lock_rotation = true
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	(shape.shape as RectangleShape2D).size = Vector2(SIZE, SIZE)
	add_child(shape)
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.5


func core_pushed(direction: Vector2, speed: float) -> void:
	sleeping = false
	linear_velocity = direction * speed
	# A hop, so pushing down at it does not just pin it to the floor.
	linear_velocity.y = minf(linear_velocity.y, -speed * 0.35)


func struck(direction: Vector2, power: float) -> void:
	sleeping = false
	linear_velocity = direction * (100.0 + 50.0 * power) + Vector2(0, -90.0)
	HitNumber.pop(self, power, 12.0)


func reset() -> void:
	PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, _home))
	linear_velocity = Vector2.ZERO


func _draw() -> void:
	draw_rect(Rect2(-7, -7, 14, 14), Color(0.42, 0.34, 0.27))
	draw_rect(Rect2(-6, -6, 12, 12), Color(0.62, 0.5, 0.38))
	draw_line(Vector2(-5, -5), Vector2(5, 5), Color(0.42, 0.34, 0.27), 2.0)
