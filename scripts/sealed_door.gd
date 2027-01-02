@tool
extends "res://scripts/block.gd"
## A metal door with no handle. Only plasma cuts through it. Fire or electricity alone just glance off.

const METAL := Color(0.27, 0.3, 0.36)
const EDGE := Color(0.42, 0.47, 0.55)
const MELT_TIME := 0.9

var open := false
var _melting := 0.0
var _glance := 0.0
var _glance_colour := Color.WHITE


func energised(kind: StringName) -> void:
	if open or _melting > 0.0:
		return
	if kind == Elements.PLASMA:
		_melting = 0.001
	else:
		_glance = 0.25
		_glance_colour = Elements.COLOURS[kind]


## So his weapon can reach it. On its own it does nothing.
func struck(_direction: Vector2, _power: float) -> void:
	_glance = 0.15
	_glance_colour = Color.WHITE


func reset() -> void:
	open = false
	_melting = 0.0
	_shape.set_deferred(&"disabled", false)
	queue_redraw()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or (_melting == 0.0 and _glance == 0.0):
		return
	_glance = maxf(_glance - delta, 0.0)
	if _melting > 0.0 and not open:
		_melting += delta
		if _melting >= MELT_TIME:
			open = true
			_shape.set_deferred(&"disabled", true)
	queue_redraw()


func _draw() -> void:
	if open:
		# What is left of it, top and bottom.
		draw_rect(Rect2(0, 0, size.x, 6), METAL)
		draw_rect(Rect2(0, size.y - 4, size.x, 4), METAL)
		return
	var share := _melting / MELT_TIME
	var middle := size.y * 0.5
	var gap := size.y * 0.5 * maxf(share * 1.5 - 0.5, 0.0)
	for part: Rect2 in [Rect2(0, 0, size.x, middle - gap), Rect2(0, middle + gap, size.x, middle - gap)]:
		draw_rect(part, METAL)
		draw_rect(Rect2(part.position, Vector2(2, part.size.y)), EDGE)
		draw_rect(Rect2(part.position + Vector2(size.x - 2, 0), Vector2(2, part.size.y)), EDGE.darkened(0.3))
		for y in range(int(part.position.y) + 8, int(part.end.y) - 4, 16):
			draw_rect(Rect2(size.x / 2.0 - 1, y, 2, 2), EDGE)
	# The seam shows what opens it.
	var seam: Color = Elements.COLOURS[Elements.PLASMA]
	draw_rect(Rect2(size.x / 2.0 - 1, 4, 2, size.y - 8), Color(seam, 0.35 if share == 0.0 else 1.0))
	if share > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(seam, 0.35 * sin(share * PI)))
		for edge: float in [middle - gap, middle + gap]:
			draw_rect(Rect2(-1, edge - 2, size.x + 2, 4), Elements.BRIGHT[Elements.PLASMA])
	if _glance > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(_glance_colour, _glance * 2.0))
