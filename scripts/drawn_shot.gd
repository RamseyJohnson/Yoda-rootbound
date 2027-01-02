class_name DrawnShot
extends Node2D
## A shot caught by the core absorb. It bends in to his hand, shrinking as it goes.

var radius := 4.0
var colour := Color(1.0, 0.45, 0.38)
## What kind of energy it is, and how much.
var kind := &"fire"
var units := 1.0
var _power: Node
var _start := 1.0
var _speed := 90.0
var _turn := 0.0


static func catch_at(point: Vector2, size: float, tint: Color, power: Node) -> DrawnShot:
	var shot := DrawnShot.new()
	shot.radius = size
	shot.colour = tint
	shot._power = power
	shot.position = point
	shot.z_index = 3
	shot._start = maxf(point.distance_to(power.hand()), 8.0)
	shot._turn = 1.0 if randf() < 0.5 else -1.0
	return shot


func _physics_process(delta: float) -> void:
	if not _power.absorbing():
		# He stopped, so it breaks up.
		for i in 5:
			_power.player.specks.add(global_position, Vector2.from_angle(randf() * TAU) * randf_range(10, 50), colour, 0.3)
		queue_free()
		return
	var hand: Vector2 = _power.hand()
	var left := global_position.distance_to(hand)
	_speed += 420.0 * delta
	if left <= maxf(_speed * delta, 2.0):
		_power.take_in(self)
		queue_free()
		return
	# It swirls a little on the way in.
	var way := global_position.direction_to(hand).rotated(_turn * 0.55 * clampf(left / _start, 0.0, 1.0))
	global_position += way * _speed * delta
	queue_redraw()


func _draw() -> void:
	var share := clampf(global_position.distance_to(_power.hand()) / _start, 0.0, 1.0)
	var size := maxf(radius * lerpf(0.2, 1.0, share), 0.8)
	# Stretched towards his hand.
	draw_set_transform(Vector2.ZERO, global_position.angle_to_point(_power.hand()), Vector2(1.0 + 0.6 * (1.0 - share), 1.0 - 0.3 * (1.0 - share)))
	draw_circle(Vector2.ZERO, size, colour)
	draw_circle(Vector2.ZERO, size * 0.5, colour.lightened(0.6))
