extends Node
## His health. Upgrades only need to raise max_health. The bar in the HUD follows it.

signal emptied

@export var max_health := 5.0

var health := 0.0
## Counts down after he is hurt or healed, so the bar can flash.
var flash := 0.0


func _ready() -> void:
	refill()


func refill() -> void:
	health = max_health
	flash = 0.0


func share() -> float:
	return clampf(health / max_health, 0.0, 1.0)


func full() -> bool:
	return health >= max_health


func lose(amount: float) -> void:
	health = maxf(health - amount, 0.0)
	flash = 0.3
	if health == 0.0:
		emptied.emit()


func gain(amount: float) -> void:
	health = minf(health + amount, max_health)
	flash = 0.3


func _physics_process(delta: float) -> void:
	flash = maxf(flash - delta, 0.0)
