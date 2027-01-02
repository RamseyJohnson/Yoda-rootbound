extends CanvasLayer
## What he always sees on screen. Add it to a level and point `player` at Shades.

@export var player: CharacterBody2D


func _enter_tree() -> void:
	$CoreBar.core_speed = player.get_node("CoreSpeed")
	$HealthBar.player = player
	$GimerBar.player = player
	$StoredIcon.stored = player.get_node("StoredEnergy")
	$EnergyBar.energy = player.get_node("CoreEnergy")
