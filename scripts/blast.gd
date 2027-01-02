class_name Blast
extends Node2D
## A quick burst of light with specks: small explosions, and the flash. It only looks the part. Whatever makes it does the harm.

var radius := 20.0
var time := 0.22
var colour := Color.WHITE
var bright := Color.WHITE
## A plain circle of light that fills the whole radius, for the flash.
var plain := false
var _age := 0.0
var _specks: Specks


static func go(on: Node2D, at: Vector2, wide: float, kind: StringName, count := 18) -> Blast:
	var blast := Blast.new()
	blast.position = at
	blast.radius = wide
	blast.colour = Elements.COLOURS[kind]
	blast.bright = Elements.BRIGHT[kind]
	blast.z_index = 4
	on.add_sibling(blast)
	blast._spray(count)
	return blast


func _spray(count: int) -> void:
	_specks = Specks.new()
	add_child(_specks)
	for i in count:
		_specks.add(global_position, Vector2.from_angle(randf() * TAU) * randf_range(0.8, 5.0) * radius, bright if i % 3 == 0 else colour, 0.45, 0.0, 2.0 if randf() < 0.6 else 1.0)


func _process(delta: float) -> void:
	_age += delta
	if _age > time + 0.5:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var share := _age / time
	if share >= 1.0:
		return
	if plain:
		var wide := radius * minf(share * 4.0, 1.0)
		draw_circle(Vector2.ZERO, wide, Color(bright, 0.8 * (1.0 - share)))
		draw_arc(Vector2.ZERO, wide, 0.0, TAU, 48, Color(colour, 1.0 - share), 2.0)
		return
	var grown := radius * (1.0 - (1.0 - share) * (1.0 - share))
	if share < 0.5:
		draw_circle(Vector2.ZERO, grown, colour)
		draw_circle(Vector2.ZERO, grown * 0.62, bright)
	else:
		draw_arc(Vector2.ZERO, grown, 0.0, TAU, 40, Color(colour, 2.0 - share * 2.0), 3.0 * (1.2 - share))
