extends Node
## Core speed: hold the button to run faster while the stamina lasts.
## Upgrades only need to raise max_stamina and recharge_rate. The bar in the HUD follows both.

## Top speed while it is on, compared with a normal run.
@export var speed_multiplier := 1.6
## Seconds of core speed in a full bar.
@export var max_stamina := 1.2
## Stamina won back per second.
@export var recharge_rate := 0.25
## Wait after using it before the bar starts to refill.
@export var recharge_delay := 0.6
## Once emptied, the bar must refill this far before he can use it again.
@export_range(0.0, 1.0) var restart_share := 0.25

var stamina := 0.0
var active := false
## True from the moment the bar runs out until it has refilled far enough.
var exhausted := false
## The flash power-up: it costs nothing, even when the bar is empty.
var costless := false
var _delay := 0.0


func _ready() -> void:
	refill()


func refill() -> void:
	stamina = max_stamina
	exhausted = false
	_delay = 0.0


func share() -> float:
	return clampf(stamina / max_stamina, 0.0, 1.0)


## Called by the player every physics frame. `moving` is whether he is free to run and trying to.
func tick(moving: bool, delta: float) -> void:
	active = moving and (costless or not exhausted and stamina > 0.0) and Input.is_action_pressed(&"core_speed")
	if active and not costless:
		stamina = maxf(stamina - delta, 0.0)
		_delay = recharge_delay
		if stamina == 0.0:
			exhausted = true
			active = false
		return
	_delay = maxf(_delay - delta, 0.0)
	if _delay == 0.0:
		stamina = minf(stamina + recharge_rate * delta, max_stamina)
	if exhausted and share() >= restart_share:
		exhausted = false


func multiplier() -> float:
	return speed_multiplier if active else 1.0
