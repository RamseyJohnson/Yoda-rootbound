extends Node
## The energy every core move (B) draws on. Separate from core speed's stamina.
## Upgrades only need to raise max_energy and recharge_rate. The bar in the HUD follows both.

@export var max_energy := 100.0
## Energy won back per second.
@export var recharge_rate := 22.0
## Wait after using some before it starts to refill.
@export var recharge_delay := 0.7

var energy := 0.0
## Counts down after a move was refused, so the bar can flash.
var denied := 0.0
var _delay := 0.0


func _ready() -> void:
	refill()


func refill() -> void:
	energy = max_energy
	denied = 0.0
	_delay = 0.0


func share() -> float:
	return clampf(energy / max_energy, 0.0, 1.0)


func gain(amount: float) -> void:
	energy = minf(energy + amount, max_energy)


## Takes the whole amount, or nothing. Returns false if there is not enough.
func spend(amount: float) -> bool:
	if energy < amount:
		denied = 0.4
		return false
	drain(amount)
	return true


## Takes what there is, up to the amount. Returns false once it is empty.
func drain(amount: float) -> bool:
	energy = maxf(energy - amount, 0.0)
	_delay = recharge_delay
	return energy > 0.0


func _physics_process(delta: float) -> void:
	denied = maxf(denied - delta, 0.0)
	_delay = maxf(_delay - delta, 0.0)
	if _delay == 0.0:
		energy = minf(energy + recharge_rate * delta, max_energy)
