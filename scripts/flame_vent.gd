@tool
extends Node2D
## A pipe that shoots out flame every so often. It hurts, but he can absorb it if he faces it.

@export var aim := Vector2.LEFT
@export var on_time := 1.3
@export var off_time := 1.5

const REACH := 84.0
const WARNING := 0.4

var burning := false
var _clock := 0.0
var _stream: EnergyStream


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(&"sources")
	_stream = EnergyStream.new()
	add_child(_stream)


func source_at(point: Vector2) -> StringName:
	var away := point - global_position
	return Elements.FIRE if burning and away.length() < REACH and absf(aim.angle_to(away)) < 0.3 else &""


func drunk(_point: Vector2) -> void:
	pass


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock = fmod(_clock + delta, on_time + off_time)
	burning = _clock > off_time
	queue_redraw()
	if not burning:
		return
	var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player")
	_stream.player = player
	var nozzle := global_position + aim * 9.0
	# While he draws it in, it all goes to his hand.
	var drawn: bool = player.power.drawing_from(self)
	if drawn:
		_stream.feed(nozzle, (player.power.hand() - nozzle).normalized(), Elements.FIRE, delta, player.power.hand())
		return
	_stream.feed(nozzle, aim, Elements.FIRE, delta)
	var body: Rect2 = player.body_area()
	# The flame takes a moment to reach out.
	var out := minf((_clock - off_time) / 0.28, 1.0)
	for i in range(1, 8):
		if i / 8.0 <= out and body.grow(3.0).has_point(nozzle + aim * REACH * i / 8.0):
			player.take_hit(global_position, 1.0, false, null, Elements.FIRE)
			return


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, aim.angle())
	draw_rect(Rect2(-9, -6, 14, 12), Color(0.33, 0.3, 0.32))
	draw_rect(Rect2(-9, -6, 14, 2), Color(0.5, 0.46, 0.46))
	draw_rect(Rect2(5, -4, 4, 8), Color(0.24, 0.2, 0.22))
	# It glows before it goes off.
	if burning or _clock > off_time - WARNING:
		draw_rect(Rect2(7, -3, 3, 6), Elements.COLOURS[Elements.FIRE])
