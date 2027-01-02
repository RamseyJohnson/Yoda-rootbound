@tool
class_name Pool
extends Node2D
## Water in a basin. Its position is the top left corner, and the basin itself is made of blocks.
## He can swim in it, absorb from it and fill it with a jet of water. Frost freezes the top of it.

@export var size := Vector2(160, 70)
## How full it is, from 0 to 1.
@export_range(0.0, 1.0) var level := 1.0

const LEAST := 0.05

var _start := 1.0
var _age := 0.0
var _specks: Specks


func _ready() -> void:
	z_index = 2
	if Engine.is_editor_hint():
		return
	_start = level
	add_to_group(&"pools")
	add_to_group(&"sources")
	_specks = Specks.new()
	add_child(_specks)


func surface() -> float:
	return global_position.y + size.y * (1.0 - maxf(level, LEAST))


func has(point: Vector2) -> bool:
	return point.x > global_position.x and point.x < global_position.x + size.x and point.y > surface() and point.y < global_position.y + size.y


func source_at(point: Vector2) -> StringName:
	return Elements.WATER if level > 0.1 and has(point) else &""


func drunk(point: Vector2) -> void:
	splash(point.x, 4)


## For the jet: anywhere down in the basin. What hits the sides runs down.
func in_basin(point: Vector2) -> bool:
	return point.x > global_position.x and point.x < global_position.x + size.x and point.y > minf(surface() - 9.0, global_position.y + 3.0) and point.y < global_position.y + size.y


func pour(delta: float) -> void:
	level = minf(level + delta * 3600.0 / (size.x * size.y), 1.0)
	if randf() < 0.5:
		splash(global_position.x + randf() * size.x, 1)


func splash(x: float, count: int) -> void:
	for i in count:
		_specks.add(Vector2(x + randf_range(-5, 5), surface()), Vector2(randf_range(-50, 50), randf_range(-120, -30)), Elements.BRIGHT[Elements.WATER], 0.4, 0.0, 2.0)


func freeze_at(x: float, wide: float, time: float) -> void:
	var from := maxf(x - wide / 2.0, global_position.x)
	var to := minf(x + wide / 2.0, global_position.x + size.x)
	if to - from < 4.0:
		return
	for patch in get_children():
		if patch is IcePatch and not patch.is_queued_for_deletion() and absf(patch.global_position.x - from) < 7.0 and patch.size.x >= to - from - 1.0:
			patch.left = maxf(patch.left, time)
			return
	var patch := IcePatch.new()
	patch.size = Vector2(to - from, 6)
	patch.one_way = true
	patch.left = time
	patch.position = Vector2(from - global_position.x, surface() - global_position.y)
	add_child(patch)


func reset() -> void:
	level = _start


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _draw() -> void:
	var blue: Color = Elements.COLOURS[Elements.WATER]
	var top := size.y * (1.0 - maxf(level, LEAST))
	draw_rect(Rect2(0, top + 2, size.x, size.y - top - 2), Color(blue.darkened(0.35), 0.5))
	# The light fades with depth.
	draw_rect(Rect2(0, top + 2, size.x, minf(16, size.y - top - 2)), Color(blue, 0.18))
	for x in range(0, int(size.x), 4):
		var wave := roundf(sin(_age * 2.4 + x * 0.09) * 1.2)
		draw_rect(Rect2(x, top + wave, minf(4, size.x - x), 2), Color(Elements.BRIGHT[Elements.WATER], 0.85))
		draw_rect(Rect2(x, top + wave + 2, minf(4, size.x - x), 2), Color(blue, 0.6))
