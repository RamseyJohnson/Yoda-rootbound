extends Control
## Shows the energy he is holding: what kind, how many shots are left, and round the edge, how long he has to use them.
## It is small on purpose, and only there while he holds something. Once it is a power-up, he or his weapon shows it.

const MIDDLE := Vector2(8, 8)
const RADIUS := 7.0
const DARK := Color(0.1, 0.14, 0.15, 0.92)
const FRAME := Color(0.3, 0.38, 0.38)
## Small pictures, one string for each row.
const PICTURES := {
	&"fire": ["..#..", ".##..", ".###.", "#####", "#####", ".###."],
	&"electric": ["...#.", "..#..", ".###.", "..#..", ".#..."],
	&"frost": ["#.#.#", ".###.", "##.##", ".###.", "#.#.#"],
	&"spores": [".#...", "....#", "..#..", "#....", "...#."],
	&"plasma": ["....#", "...#.", "..#..", ".#...", "#...."],
	&"water": ["..#..", "..#..", ".###.", "#####", "#####", ".###."],
	&"smoke": [".##..", "####.", ".####", "..##.", ".#..."],
	&"storm": [".###.", "#####", "..#..", ".#...", "..#.."],
	&"flash": ["#.#.#", ".....", "#.#.#", ".....", "#.#.#"],
	&"growth": ["##...", "###.#", "..###", "..#..", "..#.."],
}

var stored: StoredEnergy
var _pop := 0.0
var _last := 0.0


func _process(delta: float) -> void:
	_pop = move_toward(_pop, 0.0, delta * 5.0)
	if stored.amount > _last + 0.01 or stored.combined > 0.3:
		_pop = 1.0
	_last = stored.amount
	queue_redraw()


func _draw() -> void:
	if stored.amount <= 0.0:
		return
	var white := stored.flash > 0.0
	var colour: Color = Elements.ICONS[stored.kind]
	# It blinks when it is about to go.
	if stored.time_left < 1.3 and int(stored.time_left * 9.0) % 2 == 0:
		colour = colour.darkened(0.45)
	draw_circle(MIDDLE, RADIUS + _pop * 1.5, Color.WHITE if white else DARK)
	draw_arc(MIDDLE, RADIUS, 0.0, TAU, 32, FRAME, 1.0)
	draw_arc(MIDDLE, RADIUS, -PI / 2.0, -PI / 2.0 + TAU * stored.share(), 32, colour.lightened(0.4), 1.5)
	var picture: Array = PICTURES[stored.kind]
	for y in picture.size():
		for x in 5:
			if picture[y][x] == "#":
				draw_rect(Rect2(MIDDLE + Vector2(x - 2.5, y - picture.size() / 2.0).floor(), Vector2.ONE), colour.lightened(0.35 if y >= picture.size() / 2 else 0.1))
	for i in int(stored.limit):
		draw_rect(Rect2(MIDDLE.x - 5.0 + i * 4.0, 18.0, 2, 2), (Color.WHITE if white else colour) if stored.amount > i + 0.01 else DARK)
