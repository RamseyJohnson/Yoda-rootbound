class_name Coal
extends Node2D
## A hot coal fired by a Stoker. It flies straight, and breaks on walls, floors and loose objects.
## The core absorb draws it in.

const RADIUS := 3.5
const COLOUR := Color(1.0, 0.56, 0.24)
const EMBER := Color(1.0, 0.72, 0.36, 0.9)

var velocity := Vector2.ZERO
var damage := 1.0
var _life := 4.0
var _ember_timer := 0.0
var _dodged := false
var _specks: Specks


static func fire(from: Vector2, speed: Vector2, hurt: float) -> Coal:
	var coal := Coal.new()
	coal.position = from
	coal.velocity = speed
	coal.damage = hurt
	coal.z_index = 2
	return coal


func _ready() -> void:
	_specks = Specks.new()
	add_child(_specks)


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player")
	var step := velocity * delta
	var ray := PhysicsRayQueryParameters2D.create(global_position, global_position + step + velocity.normalized() * RADIUS, 1 | 4, [player.get_rid()] if player else [])
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if hit:
		if hit.collider is CoreObject:
			hit.collider.sleeping = false
			hit.collider.linear_velocity += velocity.normalized() * 50.0 / hit.collider.weight
		_burst(hit.position, hit.normal)
		return
	global_position += step
	_ember_timer -= delta
	if _ember_timer <= 0.0:
		_ember_timer = 0.03
		_specks.add(global_position, -velocity * 0.1 + Vector2(randf_range(-12, 12), randf_range(-16, 4)), EMBER, 0.35, 0.0, 2.0 if randf() < 0.4 else 1.0)
	if player and not player.dead:
		if player.power.draw_in(global_position, RADIUS, COLOUR):
			queue_free()
			return
		# A coal he dodges through doesn't get a second try at him.
		if not _dodged and player.body_area().grow(RADIUS - 1.0).has_point(global_position):
			if player.take_hit(global_position - velocity.normalized() * 10.0, damage):
				_burst(global_position, -velocity.normalized())
				return
			_dodged = true
	queue_redraw()


func _burst(at: Vector2, normal: Vector2) -> void:
	# The specks outlive it, so they are handed to the room.
	remove_child(_specks)
	add_sibling(_specks)
	for i in 9:
		_specks.add(at, (normal + Vector2.from_angle(randf() * TAU) * 0.9) * randf_range(25, 90), EMBER, 0.4, 0.0, 2.0 if randf() < 0.5 else 1.0)
	get_tree().create_timer(0.6).timeout.connect(_specks.queue_free)
	queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, RADIUS + 1.5, Color(COLOUR, 0.28))
	draw_circle(Vector2.ZERO, RADIUS, COLOUR)
	draw_circle(Vector2.ZERO, RADIUS - 1.8, Color(1.0, 0.94, 0.72))
