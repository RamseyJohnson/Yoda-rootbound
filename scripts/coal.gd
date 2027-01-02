class_name Coal
extends Node2D
## A hot coal fired by a Stoker. It flies straight, and breaks on walls, floors and loose objects.
## Shots that can be absorbed are yellow. The core absorb draws it in. A well-timed core push knocks it back at whatever fired it.

const COLOUR := Color(1.0, 0.8, 0.22)
const EMBER := Color(1.0, 0.82, 0.4, 0.9)
## Once it is his, it turns pale.
const RETURNED := Color(0.62, 0.95, 0.88)
const RETURN_SPEED := 1.9
const RETURN_DAMAGE := 3.0
## It bends towards whatever fired it, if the push was within this angle of it.
const RETURN_HELP := PI / 3.0

var velocity := Vector2.ZERO
var damage := 1.0
var radius := 3.5
## Whatever fired it.
var shooter: Node2D
## True once he has knocked it back.
var his := false
## What kind of energy it is.
var kind := Elements.FIRE
var _life := 4.0
var _ember_timer := 0.0
var _dodged := false
var _specks: Specks


static func fire(from: Vector2, speed: Vector2, hurt: float, by: Node2D = null) -> Coal:
	var coal := Coal.new()
	coal.position = from
	coal.velocity = speed
	coal.damage = hurt
	coal.shooter = by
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
	var ray := PhysicsRayQueryParameters2D.create(global_position, global_position + step + velocity.normalized() * radius, 1 | 4 | (2 if his else 0), [player.get_rid()] if player else [])
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if hit:
		if his and (hit.collider.has_method(&"struck") or hit.collider.has_method(&"energised")):
			var power := RETURN_DAMAGE * (2.0 if radius > 5.0 else 1.0)
			# It counts as the core, so it stops yellow attacks.
			Elements.strike(hit.collider, velocity.normalized(), power, kind, true)
			if hit.collider.has_method(&"choke"):
				hit.collider.choke()
		elif hit.collider is CoreObject:
			hit.collider.sleeping = false
			hit.collider.linear_velocity += velocity.normalized() * 50.0 / hit.collider.weight
		_burst(hit.position, hit.normal)
		return
	global_position += step
	_ember_timer -= delta
	if _ember_timer <= 0.0:
		_ember_timer = 0.03
		_specks.add(global_position, -velocity * 0.1 + Vector2(randf_range(-12, 12), randf_range(-16, 4)), Color(RETURNED, 0.9) if his else EMBER if kind == Elements.FIRE else Elements.COLOURS[kind], 0.35, 0.0, 2.0 if randf() < 0.4 else 1.0)
	if player and not player.dead and not his:
		var way: Vector2 = player.power.knock_back(global_position)
		if way != Vector2.ZERO:
			_turn_back(way)
			return
		if player.power.draw_in(global_position, radius, Elements.COLOURS[kind] if kind != Elements.FIRE else COLOUR, kind, 2.0 if radius > 5.0 else 1.0):
			queue_free()
			return
		# A coal he dodges through doesn't get a second try at him.
		if not _dodged and player.body_area().grow(radius - 1.0).has_point(global_position):
			if player.take_hit(global_position - velocity.normalized() * 10.0, damage, false, shooter, kind):
				_burst(global_position, -velocity.normalized())
				return
			_dodged = true
	queue_redraw()


func _turn_back(way: Vector2) -> void:
	his = true
	_life = 4.0
	if is_instance_valid(shooter):
		var home := shooter.global_position + Vector2(0, -15) - global_position
		if absf(way.angle_to(home)) < RETURN_HELP:
			way = home.normalized()
	velocity = way * velocity.length() * RETURN_SPEED
	for i in 14:
		_specks.add(global_position, (way + Vector2.from_angle(randf() * TAU) * 0.8) * randf_range(40, 140), Color(RETURNED, 0.95), 0.35, 0.0, 2.0)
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
	if kind != Elements.FIRE and not his:
		EnergyShot.draw(self, kind, velocity.normalized(), radius, 4.0 - _life)
		# The yellow ring means he can absorb it.
		draw_arc(Vector2.ZERO, radius + 2.5, 0.0, TAU, 20, Color(COLOUR, 0.85), 1.0)
		return
	var colour := RETURNED if his else COLOUR
	draw_circle(Vector2.ZERO, radius + 1.5, Color(colour, 0.28))
	draw_circle(Vector2.ZERO, radius, colour)
	draw_circle(Vector2.ZERO, radius * 0.5, Color(1.0, 0.94, 0.72))
