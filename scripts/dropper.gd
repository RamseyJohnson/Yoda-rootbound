extends Node2D
## Drops or throws a practice object every few seconds, for catching.

@export var kind := CoreObject.Kind.BALL
@export var size := 14.0
@export var weight := 1.0
@export var interval := 2.6
@export var launch := Vector2.ZERO
## Seconds an object lasts before it is cleared away.
@export var lifetime := 7.0

var _timer := 0.5
var _things: Array[Dictionary] = []


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = interval
		var thing := CoreObject.new()
		thing.kind = kind
		thing.size = size
		thing.weight = weight
		add_child(thing)
		thing.linear_velocity = launch
		thing.angular_velocity = 3.0
		_things.append({body = thing, left = lifetime})
	for thing in _things:
		if thing.body.held:
			thing.left = maxf(thing.left, 3.0)
		thing.left -= delta
		if thing.left <= 0.0:
			thing.body.queue_free()
	_things = _things.filter(func(thing: Dictionary) -> bool: return thing.left > 0.0)


func _draw() -> void:
	draw_rect(Rect2(-12, -6, 24, 6), Color(0.45, 0.3, 0.34))
	draw_rect(Rect2(-8, 0, 16, 3), Color(0.72, 0.42, 0.4))
