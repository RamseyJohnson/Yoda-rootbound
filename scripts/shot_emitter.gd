extends Node2D
## Fires harmless test shots to the left, at jumping height, and counts hits and dodges.

const RADIUS := 4.0

@export var interval := 1.5
@export var shot_speed := 110.0
@export var reach := 640.0
@export var player: CharacterBody2D

var hits := 0
var dodges := 0
var _timer := 0.0
var _shots: Array[Dictionary] = []


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = interval
		_shots.append({x = -12.0, passed = false, hit = false})
	# His body is 10 wide and 26 tall, measured up from his feet.
	var body := Rect2(to_local(player.global_position) - Vector2(5, 26), Vector2(10, 26)).grow(RADIUS)
	for shot in _shots:
		shot.x -= shot_speed * delta
		if shot.hit:
			continue
		# His open hand meets it a little before it reaches him.
		if body.grow_individual(10.0, 0.0, 10.0, 0.0).has_point(Vector2(shot.x, 0.0)) and player.power.absorb(to_global(Vector2(shot.x, 0.0))):
			shot.hit = true
		elif body.has_point(Vector2(shot.x, 0.0)):
			if player.take_hit():
				shot.hit = true
				hits += 1
			else:
				shot.passed = true
		elif shot.passed:
			shot.passed = false
			dodges += 1
	_shots = _shots.filter(func(shot: Dictionary) -> bool: return shot.x > -reach and not shot.hit)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-10, -8, 20, 16), Color(0.45, 0.3, 0.34))
	draw_rect(Rect2(-14, -3, 5, 6), Color(0.72, 0.42, 0.4))
	for shot in _shots:
		draw_circle(Vector2(shot.x, 0.0).round(), RADIUS, Color(1.0, 0.45, 0.38))
		draw_circle(Vector2(shot.x, 0.0).round(), RADIUS - 2.0, Color(1.0, 0.85, 0.7))
