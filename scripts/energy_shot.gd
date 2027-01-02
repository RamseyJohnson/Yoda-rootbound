class_name EnergyShot
extends Node2D
## A shot of stored energy that he fires back.

const RADIUS := 4.0

var kind := Elements.FIRE
var velocity := Vector2.ZERO
var _life := 2.5
var _age := 0.0
var _timer := 0.0
## What it has already gone through.
var _passed: Array[RID] = []
var _specks: Specks


static func fire(from: Vector2, way: Vector2, which: StringName) -> EnergyShot:
	var shot := EnergyShot.new()
	shot.kind = which
	shot.position = from
	shot.velocity = way * Elements.SHOTS[which].speed
	shot.z_index = 2
	return shot


func _ready() -> void:
	_specks = Specks.new()
	add_child(_specks)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > _life:
		queue_free()
		return
	var way := velocity.normalized()
	var step := velocity * delta
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player")
	var skip := _passed.duplicate()
	if player:
		skip.append(player.get_rid())
	var ray := PhysicsRayQueryParameters2D.create(global_position, global_position + step + way * RADIUS, 1 | 2 | 4, skip)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if hit:
		Elements.strike(hit.collider, way, Elements.SHOTS[kind].power, kind, true)
		_spray(hit.position, hit.normal, 12)
		if Elements.SHOTS[kind].pierces and hit.collider is CharacterBody2D:
			_passed.append(hit.rid)
		else:
			# The specks outlive it, so they are handed to the room.
			remove_child(_specks)
			add_sibling(_specks)
			get_tree().create_timer(0.6).timeout.connect(_specks.queue_free)
			queue_free()
			return
	global_position += step
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.02
		_specks.add(global_position + Vector2(randf_range(-2, 2), randf_range(-2, 2)), -velocity * 0.08 + Vector2(randf_range(-20, 20), randf_range(-22, 10)), Color(Elements.COLOURS[kind], 0.9), 0.3, 0.0, 2.0 if randf() < 0.5 else 1.0)
	queue_redraw()


func _spray(at: Vector2, normal: Vector2, count: int) -> void:
	for i in count:
		_specks.add(at, (normal + Vector2.from_angle(randf() * TAU) * 0.9) * randf_range(25, 110), Elements.BRIGHT[kind] if i % 3 == 0 else Elements.COLOURS[kind], 0.4, 0.0, 2.0 if randf() < 0.5 else 1.0)


func _draw() -> void:
	draw(self, kind, velocity.normalized(), RADIUS, _age)


## Draws a ball of one kind of energy. Enemy shots use this too.
static func draw(on: CanvasItem, which: StringName, way: Vector2, radius: float, age: float) -> void:
	var colour: Color = Elements.COLOURS[which]
	var bright: Color = Elements.BRIGHT[which]
	match which:
		Elements.ELECTRIC:
			on.draw_circle(Vector2.ZERO, radius + 1.5, Color(colour, 0.3))
			on.draw_circle(Vector2.ZERO, radius * 0.75, bright)
			# Arcs that jump about.
			for i in 4:
				var turn := TAU * i / 4.0 + floorf(age * 22.0) * 1.9
				var out := Vector2.from_angle(turn)
				var bend := out.rotated(0.7 if i % 2 else -0.7) * (radius + 1.0)
				on.draw_polyline(PackedVector2Array([out * radius * 0.5, bend, out * (radius + 4.0)]), colour, 1.0)
		Elements.PLASMA:
			# A long, thin lance.
			for i in 7:
				on.draw_circle(-way * i * 3.0, maxf(radius + 1.5 - i * 0.7, 0.8), Color(colour, 0.3))
			on.draw_line(-way * 18.0, way * radius, colour, 3.0)
			on.draw_line(-way * 12.0, way * radius, bright, 1.0)
		_:
			on.draw_circle(Vector2.ZERO, radius + 1.5, Color(colour, 0.3))
			on.draw_circle(Vector2.ZERO, radius, colour)
			on.draw_circle(Vector2.ZERO, radius * 0.5, bright)
