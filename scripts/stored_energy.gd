class_name StoredEnergy
extends Node
## Energy he has absorbed and can shoot back for a while. One shot absorbed is one unit.
## A steady stream, such as a flame, can add and use parts of a unit.

## The most he can hold.
@export var limit := 3.0
## How long he can hold on to one unit, and how much longer for each more.
@export var hold_time := 5.0
@export var extra_time := 2.0

const FLASH := 0.14

## What kind it is, such as "fire". Empty when he has none.
var kind := &""
var amount := 0.0
var time_left := 0.0
var full_time := 1.0
## Counts down after he reaches the limit, for the white flash.
var flash := 0.0
## Counts down after he tried to shoot with nothing stored.
var denied := 0.0


func full() -> bool:
	return amount >= limit - 0.01


## Share of the time still left.
func share() -> float:
	return clampf(time_left / full_time, 0.0, 1.0)


## Returns true if this is what filled him up. A different kind replaces what he had.
func add(which: StringName, units: float) -> bool:
	if which != kind:
		amount = 0.0
	var was_full := full()
	kind = which
	amount = minf(amount + units, limit)
	full_time = hold_time + extra_time * maxf(amount - 1.0, 0.0)
	time_left = full_time
	if full() and not was_full:
		flash = FLASH
		return true
	return false


## Takes some to shoot with. The time goes down by the same share, so none is ever left without time to use it.
func use(units: float) -> bool:
	if amount < units - 0.01:
		denied = 0.3
		return false
	time_left *= (amount - units) / amount
	amount -= units
	if amount <= 0.01:
		clear()
	return true


func clear() -> void:
	kind = &""
	amount = 0.0
	time_left = 0.0


func _physics_process(delta: float) -> void:
	flash = maxf(flash - delta, 0.0)
	denied = maxf(denied - delta, 0.0)
	if amount > 0.0:
		time_left -= delta
		if time_left <= 0.0:
			clear()
