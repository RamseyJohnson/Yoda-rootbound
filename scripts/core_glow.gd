extends Node2D
## Light on his palms while he charges, and the curved edge of the shield.

const GOLD := Color(1.0, 0.8, 0.4)
const PALE := Color(0.82, 0.85, 0.85)

@onready var power: Node = $"../CorePower"


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var facing: int = power.player.facing
	if power.mode == power.Mode.SHIELD:
		var flare: float = power.impact * 5.0
		var pulse := 0.55 + 0.12 * sin(Time.get_ticks_msec() / 70.0) + flare * 0.4
		var middle := 0.0 if facing > 0 else PI
		for layer in 3:
			var radius := 21.0 - layer * 2.0 - flare * 2.0
			var half := 1.0 - layer * 0.16
			draw_arc(Vector2(0, -14), radius, middle - half, middle + half, 18, Color(PALE if layer else Color(0.96, 0.97, 0.97), pulse / (layer + 1.0)), 1.0)
	elif power.mode == power.Mode.CHARGE:
		var size := 1.0 + roundf(power.strength_share() * 2.0)
		var spots: Array = [Vector2(13, -11), Vector2(-12, -10)]
		if not power.lifted.is_empty():
			spots = [Vector2(14, -23)]
		for spot: Vector2 in spots:
			draw_rect(Rect2(Vector2(spot.x * facing, spot.y - size).round() - Vector2(size, size) / 2.0, Vector2(size, size)), Color(GOLD, 0.9))
