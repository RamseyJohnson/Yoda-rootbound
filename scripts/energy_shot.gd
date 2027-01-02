class_name EnergyShot
extends Node2D
## Plasma: a thin, straight, quick red bolt, with a small explosion wherever it hits. It carries on through enemies.
## `draw` also draws enemy shots of every kind.

const SPEED := 900.0
const LENGTH := 26.0
const POWER := 3.0
const SPLASH := 1.0
const SPLASH_RADIUS := 20.0

var kind := Elements.PLASMA
var velocity := Vector2.ZERO
var _life := 1.2
var _flown := 0.0
## What it has already gone through.
var _passed: Array[RID] = []


static func fire(from: Vector2, way: Vector2) -> EnergyShot:
	var shot := EnergyShot.new()
	shot.position = from
	shot.velocity = way * SPEED
	shot.z_index = 2
	return shot


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	var way := velocity.normalized()
	var step := velocity * delta
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player")
	# It is fast enough to meet more than one thing in a frame.
	for i in 4:
		var skip := _passed.duplicate()
		if player:
			skip.append(player.get_rid())
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + step, 1 | 2 | 4, skip))
		if not hit:
			break
		_explode(hit, way)
		if hit.collider is CharacterBody2D:
			_passed.append(hit.rid)
		else:
			queue_free()
			return
	global_position += step
	_flown += step.length()
	queue_redraw()


func _explode(hit: Dictionary, way: Vector2) -> void:
	Elements.strike(hit.collider, way, POWER, kind, true)
	Blast.go(self, hit.position, SPLASH_RADIUS * 0.7, kind, 14)
	for body in Elements.around(self, hit.position + hit.normal * 3.0, SPLASH_RADIUS, [hit.collider]):
		Elements.strike(body, (body.global_position - hit.position).normalized(), SPLASH, kind, true)
	var player: Node2D = get_tree().get_first_node_in_group(&"player")
	if player:
		player.get_node("Camera").shake(1.5)


func _draw() -> void:
	var way := velocity.normalized()
	var back := -way * minf(LENGTH, _flown)
	draw_line(back, Vector2.ZERO, Color(Elements.COLOURS[kind], 0.35), 4.0)
	draw_line(back, Vector2.ZERO, Elements.COLOURS[kind], 2.0)
	draw_line(back * 0.8, Vector2.ZERO, Elements.BRIGHT[kind], 1.0)


## Draws a ball of one kind of energy.
static func draw(on: CanvasItem, which: StringName, _way: Vector2, radius: float, age: float) -> void:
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
		Elements.FROST:
			draw_ice(on, radius, age * 4.0)
		Elements.SPORES:
			for i in 7:
				var turn := age * 2.0 + i * 2.4
				on.draw_rect(Rect2((Vector2.from_angle(turn) * radius * (0.3 + 0.16 * i)).round(), Vector2(2, 2)), bright if i % 3 == 0 else colour)
		_:
			on.draw_circle(Vector2.ZERO, radius + 1.5, Color(colour, 0.3))
			on.draw_circle(Vector2.ZERO, radius, colour)
			on.draw_circle(Vector2.ZERO, radius * 0.5, bright)


## A tumbling block of ice.
static func draw_ice(on: CanvasItem, half: float, turn: float) -> void:
	var corners := PackedVector2Array()
	for i in 4:
		corners.append(Vector2.from_angle(turn + TAU * i / 4.0) * half * 1.35)
	on.draw_colored_polygon(corners, Elements.COLOURS[Elements.FROST])
	on.draw_colored_polygon(PackedVector2Array([corners[0], corners[1], Vector2.ZERO]), Elements.BRIGHT[Elements.FROST])
	corners.append(corners[0])
	on.draw_polyline(corners, Elements.BRIGHT[Elements.FROST], 1.0)
