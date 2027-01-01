extends Node2D
## Light on his palms while he charges or absorbs.

const GOLD := Color(1.0, 0.8, 0.4)

@onready var power: Node = $"../CorePower"


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var facing: int = power.player.facing
	if power.mode == power.Mode.ABSORB:
		# A small bright point in his palm, that swells as it takes something in.
		var size: float = 2.0 + roundf(power.impact * 15.0)
		draw_rect(Rect2((power.hand() - global_position).round() - Vector2(size, size) / 2.0, Vector2(size, size)), Color(0.95, 1.0, 0.98, 0.9))
	elif power.mode == power.Mode.CHARGE:
		var size := 1.0 + roundf(power.strength_share() * 2.0)
		var spots: Array = [Vector2(13, -11), Vector2(-12, -10)]
		if not power.lifted.is_empty():
			spots = [Vector2(14, -23)]
		for spot: Vector2 in spots:
			draw_rect(Rect2(Vector2(spot.x * facing, spot.y - size).round() - Vector2(size, size) / 2.0, Vector2(size, size)), Color(GOLD, 0.9))
