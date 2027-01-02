class_name StatusMarks
extends Node2D
## Shows what energy has done to an enemy: ice round it, roots on it, stars when it is stunned, and z's while it sleeps.

var enemy: Enemy
var _age := 0.0


func _ready() -> void:
	z_index = 1


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _draw() -> void:
	if enemy.state == Enemy.State.DEAD:
		return
	var size := enemy.body_size
	if enemy.state == Enemy.State.FROZEN:
		var ice := Rect2(-size.x / 2.0 - 8.0, -size.y - 9.0, size.x + 16.0, size.y + 9.0)
		if Enemy.FREEZE_TIME - enemy._time < 0.6 and int(_age * 24.0) % 2 == 0:
			ice.position.x += 1.0
		draw_rect(ice, Color(Elements.COLOURS[Elements.FROST], 0.42))
		draw_rect(ice, Elements.BRIGHT[Elements.FROST], false, 1.0)
		draw_line(ice.position + Vector2(3, 10), ice.position + Vector2(10, 3), Color(1, 1, 1, 0.9), 1.0)
		draw_line(ice.position + Vector2(3, 14), ice.position + Vector2(14, 3), Color(1, 1, 1, 0.5), 1.0)
	if enemy._rooted > 0.0:
		var green: Color = Elements.COLOURS[Elements.GROWTH]
		for i in 4:
			var x := lerpf(-size.x / 2.0 - 2.0, size.x / 2.0 + 2.0, i / 3.0)
			var tall := size.y * (0.75 if i % 2 else 0.5) * minf((Enemy.ROOT_TIME - enemy._rooted) * 6.0, 1.0)
			var bend := 3.0 if i < 2 else -3.0
			draw_polyline(PackedVector2Array([Vector2(x, 0), Vector2(x - bend, -tall * 0.5), Vector2(x + bend, -tall)]), green.darkened(0.3), 2.0)
			draw_rect(Rect2(x + bend - 1, -tall - 1, 3, 2), Elements.BRIGHT[Elements.GROWTH])
	if enemy.state == Enemy.State.ASLEEP:
		var font := ThemeDB.fallback_font
		for i in 3:
			var rise := fmod(_age * 0.6 + i / 3.0, 1.0)
			draw_string(font, Vector2(6.0 + rise * 9.0, -size.y - 2.0 - rise * 16.0).round(), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.85, 1.0, 0.75, 1.0 - rise))
	elif enemy._drowsy > 0.0:
		for i in ceili(enemy._drowsy * 3.0):
			draw_rect(Rect2(-5 + i * 4, -size.y - 6, 2, 2), Elements.COLOURS[Elements.SPORES])
	if enemy.state == Enemy.State.STAGGER and enemy._daze > 0.3:
		for i in 3:
			var turn := _age * 5.0 + TAU * i / 3.0
			var spot := Vector2(cos(turn) * 9.0, -size.y - 5.0 + sin(turn) * 2.5).round()
			draw_rect(Rect2(spot - Vector2(1, 0), Vector2(3, 1)), Color(1.0, 0.95, 0.5))
			draw_rect(Rect2(spot - Vector2(0, 1), Vector2(1, 3)), Color(1.0, 0.95, 0.5))
