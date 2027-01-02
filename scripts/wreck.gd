class_name Wreck
extends Node2D
## What is left of a droid. It buzzes now and then, and he can absorb electricity from it until it runs out.

@export var charge := 3.0
## Seconds until it crumbles. 0 means never.
@export var lasts := 14.0
@export var picture: Texture2D
@export var region := Rect2(144, 160, 48, 40)
@export var mirrored := false

var _buzz := 0.6
var _buzzing := 0.0
var _age := 0.0
var _start := 0.0
var _specks: Specks


func _ready() -> void:
	z_index = -1
	_start = charge
	add_to_group(&"sources")
	_specks = Specks.new()
	add_child(_specks)
	if picture == null:
		picture = load("res://assets/monsters/stoker/death.png")


func source_at(point: Vector2) -> StringName:
	return Elements.ELECTRIC if charge > 0.0 and Rect2(global_position + Vector2(-15, -19), Vector2(30, 21)).has_point(point) else &""


func drunk(_point: Vector2) -> void:
	charge -= 1.0
	_buzzing = 0.3


func reset() -> void:
	charge = _start


func _process(delta: float) -> void:
	_age += delta
	_buzz -= delta
	_buzzing = maxf(_buzzing - delta, 0.0)
	if _buzz <= 0.0 and charge > 0.0:
		_buzz = randf_range(0.5, 2.0)
		_buzzing = randf_range(0.12, 0.35)
		for i in 7:
			_specks.add(global_position + Vector2(randf_range(-10, 10), randf_range(-14, -3)), Vector2(randf_range(-60, 60), randf_range(-90, -20)), Elements.BRIGHT[Elements.ELECTRIC], 0.35, 0.0, 1.0 if i % 2 else 2.0)
	if lasts > 0.0 and _age > lasts:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var fading := clampf(lasts - _age, 0.0, 1.0) if lasts > 0.0 else 1.0
	# It twitches as it buzzes.
	var twitch := float(int(_age * 40.0) % 2) if _buzzing > 0.0 else 0.0
	draw_set_transform(Vector2(twitch, 0), 0.0, Vector2(-1 if mirrored else 1, 1))
	draw_texture_rect_region(picture, Rect2(-region.size.x / 2.0, -region.size.y, region.size.x, region.size.y), region, Color(0.8, 0.8, 0.85, fading))
	draw_set_transform(Vector2.ZERO)
	if _buzzing > 0.0:
		var beat := int(_age * 24.0)
		for i in 2:
			var from := Vector2(sin(beat * 1.7 + i * 2.0) * 12.0, -3.0)
			Storm.jagged(self, from, Vector2(cos(beat * 2.3 + i) * 11.0, -13.0), 4.0, beat + i * 9, 0.95, Elements.ELECTRIC, 1)
