@tool
class_name SourceArea
extends Node2D
## Something in the world that he can absorb energy from. Anything in the "sources" group can have:
## - source_at(point), the kind of energy there, or nothing
## - drunk(point), called each time he takes some
## This one is a plain area. Its position is the top left corner. What it looks like depends on `look`.

enum Look { WATERFALL, SHALLOWS, SPORES, POWER_BOX }

@export var look := Look.WATERFALL
@export var size := Vector2(24, 90)

var _age := 0.0
var _flare := 0.0
var _spark := 0.0
var _specks: Specks


func _ready() -> void:
	z_index = 2 if look == Look.SHALLOWS or look == Look.SPORES else -2
	if Engine.is_editor_hint():
		return
	add_to_group(&"sources")
	_specks = Specks.new()
	add_child(_specks)


func kind() -> StringName:
	return [Elements.WATER, Elements.WATER, Elements.SPORES, Elements.ELECTRIC][look]


func source_at(point: Vector2) -> StringName:
	return kind() if Rect2(global_position, size).grow(3.0).has_point(point) else &""


func drunk(point: Vector2) -> void:
	_flare = 0.3
	for i in 6:
		_specks.add(point, Vector2.from_angle(randf() * TAU) * randf_range(20, 70), Elements.BRIGHT[kind()], 0.4, 0.0, 2.0)


func _process(delta: float) -> void:
	_age += delta
	_flare = maxf(_flare - delta, 0.0)
	queue_redraw()
	if Engine.is_editor_hint():
		return
	match look:
		Look.WATERFALL:
			if randf() < delta * 30.0:
				_specks.add(global_position + Vector2(randf() * size.x, size.y - 1), Vector2(randf_range(-30, 30), randf_range(-45, -10)), Elements.BRIGHT[Elements.WATER], 0.4, 0.0, 1.0)
		Look.SHALLOWS:
			var player: CharacterBody2D = get_tree().get_first_node_in_group(&"player")
			if player and player.is_on_floor() and absf(player.velocity.x) > 40.0 and source_at(player.global_position) and randf() < delta * 30.0:
				_specks.add(player.global_position + Vector2(randf_range(-5, 5), -2), Vector2(randf_range(-40, 40), randf_range(-90, -30)), Elements.BRIGHT[Elements.WATER], 0.4, 0.0, 2.0)
		Look.POWER_BOX:
			_spark -= delta
			if _spark <= 0.0:
				_spark = randf_range(0.3, 1.3)
				_flare = maxf(_flare, 0.12)
				for i in 5:
					_specks.add(global_position + size * 0.5, Vector2.from_angle(randf() * TAU) * randf_range(20, 90), Elements.BRIGHT[Elements.ELECTRIC], 0.3, 0.0, 1.0)


func _draw() -> void:
	match look:
		Look.WATERFALL:
			var blue: Color = Elements.COLOURS[Elements.WATER]
			draw_rect(Rect2(-3, -3, size.x + 6, 5), Color(0.28, 0.34, 0.35))
			draw_rect(Rect2(Vector2.ZERO, size), Color(blue.darkened(0.2), 0.6))
			for i in int(size.x / 3.0):
				var start := fmod(_age * (95.0 + i % 3 * 25.0) + i * 37.0, size.y)
				var long := 12.0 + i % 4 * 5.0
				draw_rect(Rect2(i * 3.0 + 1.0, start, 1, minf(long, size.y - start)), Color(Elements.BRIGHT[Elements.WATER], 0.75))
			draw_rect(Rect2(-2, size.y - 3, size.x + 4, 3), Color(Elements.BRIGHT[Elements.WATER], 0.7))
		Look.SHALLOWS:
			draw_rect(Rect2(Vector2.ZERO, size), Color(Elements.COLOURS[Elements.WATER], 0.42))
			for x in range(0, int(size.x), 4):
				draw_rect(Rect2(x, roundf(sin(_age * 2.0 + x * 0.14) * 0.8), minf(4, size.x - x), 1), Color(Elements.BRIGHT[Elements.WATER], 0.8))
		Look.SPORES:
			for i in int(size.x * size.y / 210.0):
				var beat := i * 2.39
				var at := Vector2(fposmod(i * 53.7 + sin(_age * 0.5 + beat) * 9.0, size.x), fposmod(i * 31.3 - _age * (3.0 + i % 3 * 2.0) + sin(_age + beat) * 4.0, size.y)).round()
				var glow := 0.45 + 0.35 * sin(_age * 1.7 + beat)
				draw_circle(at, 3.0, Color(Elements.COLOURS[Elements.SPORES], 0.16))
				draw_rect(Rect2(at, Vector2(2, 2) if i % 3 else Vector2.ONE), Color(Elements.BRIGHT[Elements.SPORES] if i % 4 == 0 else Elements.COLOURS[Elements.SPORES], glow))
		Look.POWER_BOX:
			draw_rect(Rect2(size.x * 0.5 - 1, -60, 2, 60), Color(0.2, 0.24, 0.28))
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.27, 0.31, 0.36))
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.44, 0.5, 0.56), false, 1.0)
			var lit := _flare > 0.0
			var middle := size * 0.5
			var bolt := PackedVector2Array([middle + Vector2(2, -5), middle + Vector2(-2, 0), middle + Vector2(2, 0), middle + Vector2(-2, 5)])
			draw_polyline(bolt, Elements.BRIGHT[Elements.ELECTRIC] if lit else Color(0.85, 0.72, 0.2), 1.0)
			if lit:
				Storm.jagged(self, middle, middle + Vector2.from_angle(floorf(_age * 20.0) * 2.1) * 15.0, 3.0, int(_age * 30.0), 0.9, Elements.ELECTRIC, 1)
