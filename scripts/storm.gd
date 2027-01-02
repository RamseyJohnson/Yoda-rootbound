class_name Storm
extends Node2D
## A storm overhead. Every so often, lightning strikes every enemy in view from the sky.

const LIFE := 5.0
const GAP := 0.9
const REACH := Vector2(260, 190)
const POWER := 1.5

var left := LIFE
var _next := 0.45
var _age := 0.0
## Bolts still glowing: {from, to, life, seed}
var _bolts: Array[Dictionary] = []
var _player: CharacterBody2D


## Starts one, or keeps the one that is there going for longer.
static func call_up(player: CharacterBody2D) -> Storm:
	for storm: Storm in player.get_tree().get_nodes_in_group(&"storms"):
		storm.left += LIFE
		return storm
	var storm := Storm.new()
	storm._player = player
	storm.z_index = 30
	player.add_sibling(storm)
	return storm


func _ready() -> void:
	add_to_group(&"storms")


func _physics_process(delta: float) -> void:
	_age += delta
	left -= delta
	for bolt in _bolts:
		bolt.life -= delta
	_bolts = _bolts.filter(func(bolt: Dictionary) -> bool: return bolt.life > 0.0)
	_next -= delta
	if _next <= 0.0 and left > 0.0:
		_next = GAP
		_strike_all()
	if left < -0.6:
		queue_free()
	queue_redraw()


func _strike_all() -> void:
	var middle := _player.global_position
	var struck := 0
	for body: Node2D in get_tree().get_nodes_in_group(&"enemies") + get_tree().get_nodes_in_group(&"machines"):
		var away := body.global_position - middle
		if absf(away.x) > REACH.x or absf(away.y) > REACH.y or (body is Enemy and body.state == Enemy.State.DEAD):
			continue
		struck += 1
		_bolt(body.global_position + Vector2(0, -8))
		Elements.strike(body, Vector2.DOWN, POWER if body is Enemy else 1.0, Elements.STORM, false)
	if struck == 0:
		# Nothing to hit, so it hits the ground.
		var x := middle.x + randf_range(-150, 150)
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, middle.y - 30), Vector2(x, middle.y + 90), 1))
		if hit:
			_bolt(hit.position)
	else:
		_player.get_node("Camera").shake(2.5)


func _bolt(to: Vector2) -> void:
	_bolts.append({to = to, life = 0.22, seed = randi()})
	Blast.go(self, to, 9.0, Elements.STORM, 12)


func _draw() -> void:
	var view: Vector2 = _player.get_node("Camera").get_screen_center_position()
	var dark := clampf(minf(_age, left + 0.6) * 2.0, 0.0, 1.0)
	draw_rect(Rect2(view - Vector2(300, 170), Vector2(600, 340)), Color(0.03, 0.05, 0.14, 0.34 * dark))
	# Clouds along the top.
	for i in 22:
		var x := fposmod(i * 47.0 + _age * (9.0 + i % 3 * 5.0) - view.x * 0.3, 560.0) - 280.0
		draw_circle(view + Vector2(x, -140.0 + i % 4 * 4.0 - 20.0 * (1.0 - dark)), 15.0 + i % 5 * 3.0, Color(0.15, 0.18, 0.27, dark))
	for i in 14:
		var x := fposmod(i * 71.0 + _age * 16.0 - view.x * 0.3, 560.0) - 280.0
		draw_circle(view + Vector2(x, -143.0 - 20.0 * (1.0 - dark)), 11.0 + i % 3 * 3.0, Color(0.25, 0.29, 0.4, dark))
	for bolt in _bolts:
		var from := Vector2(bolt.to.x + 14.0, view.y - 128.0)
		jagged(self, from, bolt.to, 7.0, bolt.seed + int(bolt.life * 30.0), bolt.life / 0.22, Elements.STORM)


## A jagged bolt with a few forks, from one point to another.
static func jagged(on: CanvasItem, from: Vector2, to: Vector2, sway: float, which: int, strength: float, kind: StringName, forks := 3) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = which
	var count := maxi(int(from.distance_to(to) / 9.0), 2)
	var side := (to - from).normalized().orthogonal()
	var line := PackedVector2Array([from])
	for i in range(1, count):
		line.append(from.lerp(to, float(i) / count) + side * dice.randf_range(-sway, sway))
	line.append(to)
	var colour: Color = Elements.COLOURS[kind]
	on.draw_polyline(line, Color(colour, 0.3 * strength), 5.0)
	on.draw_polyline(line, Color(colour, strength), 2.0)
	on.draw_polyline(line, Color(Elements.BRIGHT[kind], strength), 1.0)
	for i in forks:
		var start: Vector2 = line[dice.randi() % line.size()]
		var way := (to - from).normalized().rotated(dice.randf_range(-0.9, 0.9))
		var middle := start + way * 8.0 + side * dice.randf_range(-4, 4)
		on.draw_polyline(PackedVector2Array([start, middle, middle + way.rotated(dice.randf_range(-0.6, 0.6)) * 8.0]), Color(colour, 0.8 * strength), 1.0)
