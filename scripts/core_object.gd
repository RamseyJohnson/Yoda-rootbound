class_name CoreObject
extends RigidBody2D
## A box or ball that tumbles, and that the core can push, pull, lift and throw.
## Heavier things rise less, move slower and hit harder.
##
## Anything the core can affect has core_outline and core_pushed.
## If it can be lifted it also has core_hold, core_drop and core_thrown. If it can be hurt it has core_hurt.

enum Kind { BOX, BALL }

@export var kind := Kind.BOX
@export var size := 14.0
## 1 is a light wooden crate.
@export var weight := 1.0

const ICE_TIME := 8.0

var held := false
var _home := Vector2.ZERO
var _goal := Vector2.ZERO
var _held_for := 0.0
var _outline := 0.0
## Seconds left in which it can hurt what it hits.
var _flying := 0.0
var _already_hit: Array[Node2D] = []
## Whoever is moving it. It passes through them until it is clear.
var _mover: PhysicsBody2D
var _clear_wait := 0.0
var _air: CoreWarble
## Seconds it stays frozen in place.
var _iced := 0.0


func _ready() -> void:
	_home = global_position
	mass = weight
	# On a layer of its own, so he can stand on it but not cling to it or climb it.
	collision_layer = 4
	collision_mask = 1 | 4
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	var shape := CollisionShape2D.new()
	if kind == Kind.BALL:
		shape.shape = CircleShape2D.new()
		shape.shape.radius = size / 2.0
	else:
		shape.shape = RectangleShape2D.new()
		shape.shape.size = Vector2(size, size)
	add_child(shape)
	_air = CoreWarble.around(self, size)
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.6
	if kind == Kind.BALL:
		physics_material_override.bounce = clampf(0.6 - weight * 0.1, 0.1, 0.6)
		angular_damp = 1.5
	else:
		physics_material_override.bounce = 0.12


## How much slower it moves than a light crate.
func _speed_share() -> float:
	return 1.0 / sqrt(maxf(weight, 0.7))


func core_outline(strength: float) -> void:
	if strength != _outline:
		_outline = strength
		queue_redraw()


## Takes it in the air. Something already moving is caught where it is. Something at rest rises.
func core_hold(by: PhysicsBody2D) -> void:
	_free_from_ice()
	held = true
	sleeping = false
	_held_for = 0.0
	gravity_scale = 0.0
	_goal = global_position + Vector2(0.0, -3.0 if linear_velocity.length() > 40.0 else -clampf(38.0 * _speed_share(), 12.0, 38.0))
	angular_velocity += randf_range(0.6, 1.4) * (1.0 if randf() < 0.5 else -1.0) * _speed_share()
	_pass_through(by)


func core_drop() -> void:
	held = false
	sleeping = false
	gravity_scale = 1.0


func core_thrown(velocity: Vector2, by: PhysicsBody2D) -> void:
	_free_from_ice()
	core_drop()
	linear_velocity = velocity * _speed_share()
	angular_velocity = signf(velocity.x + 0.01) * randf_range(5.0, 11.0) * _speed_share()
	_flying = 1.2
	_already_hit.clear()
	_pass_through(by)


func core_pushed(direction: Vector2, speed: float) -> void:
	_free_from_ice()
	sleeping = false
	linear_velocity = direction * speed * _speed_share()
	# A hop, so pushing down at it does not just pin it to the floor.
	linear_velocity.y = minf(linear_velocity.y, -speed * 0.35 * _speed_share())
	angular_velocity = direction.x * randf_range(3.0, 7.0) * _speed_share()
	_flying = 0.8
	_already_hit.clear()


func struck(direction: Vector2, power: float) -> void:
	_free_from_ice()
	sleeping = false
	linear_velocity = (direction * (100.0 + 50.0 * power) + Vector2(0, -90.0)) * _speed_share()
	angular_velocity = direction.x * 5.0 * _speed_share()
	HitNumber.pop(self, power, size / 2.0 + 5.0)


## Frost holds it where it is, even in mid-air. He can stand on it. Hitting it or taking hold of it frees it.
func chilled() -> void:
	_iced = ICE_TIME
	held = false
	freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	set_deferred(&"freeze", true)
	queue_redraw()


func _free_from_ice() -> void:
	if _iced > 0.0:
		_iced = 0.0
		freeze = false
		sleeping = false
		queue_redraw()


func reset() -> void:
	_free_from_ice()
	core_drop()
	PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, _home))
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0


func _pass_through(by: PhysicsBody2D) -> void:
	_mover = by
	_clear_wait = 0.3
	add_collision_exception_with(by)


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if not held:
		return
	_held_for += state.step
	var goal := _goal + Vector2(0.0, sin(_held_for * 3.0) * 2.0)
	var wanted := ((goal - state.transform.origin) * 8.0).limit_length(240.0 * _speed_share())
	state.linear_velocity = state.linear_velocity.lerp(wanted, 1.0 - exp(-16.0 * _speed_share() * state.step))
	state.angular_velocity = move_toward(state.angular_velocity, clampf(state.angular_velocity, -1.2, 1.2), 30.0 * state.step)


func _physics_process(delta: float) -> void:
	_clear_wait = maxf(_clear_wait - delta, 0.0)
	if _mover and not held and _clear_wait == 0.0:
		var his_body := Rect2(_mover.global_position + Vector2(-5, -26), Vector2(10, 26)).grow(size * 0.75)
		if not his_body.has_point(global_position):
			remove_collision_exception_with(_mover)
			_mover = null
	if _iced > 0.0:
		_iced -= delta
		if _iced <= 1.2:
			queue_redraw()
		if _iced <= 0.0:
			_iced = 0.001
			_free_from_ice()
	_flying = maxf(_flying - delta, 0.0)
	_air.show_for(held or (_flying > 0.0 and linear_velocity.length() > 60.0), delta)
	if _flying > 0.0 and linear_velocity.length() > 120.0:
		_hurt_what_it_hits()


func _hurt_what_it_hits() -> void:
	var circle := CircleShape2D.new()
	circle.radius = size / 2.0 + 2.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = 2
	for found in get_world_2d().direct_space_state.intersect_shape(query):
		var body: Node2D = found.collider
		if body in _already_hit or not body.has_method(&"core_hurt"):
			continue
		_already_hit.append(body)
		body.core_hurt(clampf(sqrt(weight) * linear_velocity.length() / 150.0, 1.0, 9.0), linear_velocity.normalized())
		linear_velocity *= Vector2(-0.3, 0.6)


func _draw() -> void:
	_draw_thing()
	if _iced > 0.0 and (_iced > 1.2 or int(_iced * 12.0) % 2 == 0):
		var ice := Rect2(-size / 2.0 - 2.0, -size / 2.0 - 2.0, size + 4.0, size + 4.0)
		draw_rect(ice, Color(Elements.COLOURS[Elements.FROST], 0.45))
		draw_rect(ice, Elements.BRIGHT[Elements.FROST], false, 1.0)
		draw_line(ice.position + Vector2(3, 7), ice.position + Vector2(7, 3), Color.WHITE, 1.0)


func _draw_thing() -> void:
	var half := size / 2.0
	var heavy := clampf((weight - 1.0) / 4.0, 0.0, 1.0)
	var dark := Color(0.42, 0.34, 0.27).lerp(Color(0.2, 0.24, 0.3), heavy)
	var light := Color(0.66, 0.53, 0.39).lerp(Color(0.42, 0.48, 0.56), heavy)
	if kind == Kind.BALL:
		if _outline > 0.0:
			draw_circle(Vector2.ZERO, half + 1.0, Color(1, 1, 1, _outline * 0.75))
		dark = Color(0.5, 0.25, 0.22).lerp(dark, heavy)
		light = Color(0.86, 0.5, 0.38).lerp(light, heavy)
		draw_circle(Vector2.ZERO, half, dark)
		draw_circle(Vector2.ZERO, half - 1.0, light)
		draw_rect(Rect2(-half + 1.0, -1.0, size - 2.0, 2.0), dark)
		return
	var box := Rect2(-half, -half, size, size)
	if _outline > 0.0:
		draw_rect(box.grow(1.0), Color(1, 1, 1, _outline * 0.75))
	draw_rect(box, dark)
	draw_rect(box.grow(-1.0), light)
	if heavy > 0.4:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			draw_rect(Rect2(corner * (half - 4.0) - Vector2.ONE, Vector2(2, 2)), dark)
	else:
		draw_line(Vector2(-half + 2, -half + 2), Vector2(half - 2, half - 2), dark, 2.0)
