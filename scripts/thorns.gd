@tool
extends "res://scripts/block.gd"
## A thicket that blocks the way. Only heat clears it.

const BURN_TIME := 0.8

var gone := false
var _burning := 0.0
var _shaken := 0.0
var _age := 0.0


func energised(kind: StringName) -> void:
	if kind in Elements.HOT:
		if not gone and _burning == 0.0:
			_burning = 0.001
	else:
		_shaken = 0.2


func struck(_direction: Vector2, _power: float) -> void:
	_shaken = 0.2


func reset() -> void:
	gone = false
	_burning = 0.0
	_shape.set_deferred(&"disabled", false)
	queue_redraw()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or (_burning == 0.0 and _shaken == 0.0) or gone:
		return
	_age += delta
	_shaken = maxf(_shaken - delta, 0.0)
	if _burning > 0.0:
		_burning += delta
		if _burning > BURN_TIME:
			gone = true
			_shape.set_deferred(&"disabled", true)
	queue_redraw()


func _draw() -> void:
	if gone:
		draw_rect(Rect2(0, size.y - 3, size.x, 3), Color(0.12, 0.1, 0.1))
		return
	var burnt := _burning / BURN_TIME
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var nudge := float(int(_age * 40.0) % 2) if _shaken > 0.0 else 0.0
	for i in int(size.x * size.y / 70.0):
		var at := Vector2(dice.randf() * size.x, dice.randf() * size.y)
		var turn := dice.randf() * TAU
		var long := dice.randf_range(8, 17)
		if dice.randf() < burnt * 0.8:
			continue
		var tip := (at + Vector2.from_angle(turn) * long).clamp(Vector2(-3, 0), size + Vector2(3, 0))
		var colour := Color(0.26, 0.33, 0.17).lerp(Color(0.1, 0.07, 0.06), burnt) if i % 3 else Color(0.35, 0.27, 0.19).lerp(Color(0.1, 0.07, 0.06), burnt)
		draw_line(at + Vector2(nudge, 0), tip + Vector2(nudge, 0), colour, 2.0)
		draw_line(at.lerp(tip, 0.5), at.lerp(tip, 0.5) + Vector2.from_angle(turn + 1.3) * 4.0, colour.lightened(0.3), 1.0)
	if burnt > 0.0:
		for part in 3:
			for i in int(size.x / 5.0) * 3:
				var at := Vector2(fmod(i * 5.0, size.x) + 2.0, size.y * (1.0 - (i * 5.0 / size.x) / 3.0 * 0.9))
				var tall: float = (8.0 + 7.0 * absf(sin(_age * 10.0 + i * 1.9))) * sin(burnt * PI) * [1.0, 0.7, 0.4][part]
				draw_colored_polygon(PackedVector2Array([at + Vector2(-4.0 + part, 1), at + Vector2(sin(_age * 13.0 + i) * 2.0, -tall - 1.0), at + Vector2(4.0 - part, 1)]), [Color(0.86, 0.26, 0.08), Elements.COLOURS[Elements.FIRE], Elements.BRIGHT[Elements.FIRE]][part])
