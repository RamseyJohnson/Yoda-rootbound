class_name StoredEnergy
extends Node
## Energy he has absorbed and can shoot back for a while. One shot absorbed is one unit.
## A steady stream, such as a flame, can add and use parts of a unit.

## The most he can hold.
@export var limit := 3.0
## How long he can hold on to one unit, and how much longer for each more.
@export var hold_time := 5.0
@export var extra_time := 2.0

## How long each unit lasts once it is a power-up. Kinds that aren't listed last for the first one.
@export var weapon_time_each := 4.0
const TIMES := {&"frost": 7.0, &"spores": 5.0, &"water": 6.0, &"storm": 8.0, &"growth": 6.0}

const FLASH := 0.14

## His power-up, and for how much longer. Some are in his weapon and some on him. It is separate from what he is holding.
var weapon_kind := &""
var weapon_left := 0.0
var weapon_full := 1.0
## Counts down after two kinds combine.
var combined := 0.0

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


## Whether he could take in some of this kind, with `coming` units already on their way.
## When he is full he can still take in a different kind, if the two combine.
func takes(which: StringName, coming := 0.0) -> bool:
	if amount + coming < limit - 0.01:
		return true
	return coming == 0.0 and which != kind and Elements.combine(kind, which) not in [&"", kind]


## Returns true if this is what filled him up. A different kind combines with what he had, if it can, and
## otherwise replaces it.
func add(which: StringName, units: float) -> bool:
	var was_full := full()
	if amount > 0.0 and which != kind:
		var made := Elements.combine(kind, which)
		if made == &"":
			amount = 0.0
			was_full = false
		elif made != kind:
			combined = 0.35
			was_full = false
			which = made
		else:
			which = kind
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
	if amount <= 0.02:
		denied = 0.3
		return false
	# The last part of one still counts.
	units = minf(units, amount)
	time_left *= (amount - units) / amount
	amount -= units
	if amount <= 0.01:
		clear()
	return true


## The energy in his weapon, if that is where his power-up is.
func in_weapon() -> StringName:
	return weapon_kind if weapon_kind in Elements.IN_WEAPON else &""


## Turns everything he is holding into a power-up. Returns false if he has nothing.
func imbue() -> bool:
	if amount <= 0.01:
		denied = 0.3
		return false
	weapon_kind = kind
	weapon_left = maxf(TIMES.get(kind, weapon_time_each) * amount, 1.5)
	weapon_full = weapon_left
	clear()
	return true


func clear_weapon() -> void:
	weapon_kind = &""
	weapon_left = 0.0


func clear() -> void:
	kind = &""
	amount = 0.0
	time_left = 0.0


func _physics_process(delta: float) -> void:
	flash = maxf(flash - delta, 0.0)
	denied = maxf(denied - delta, 0.0)
	combined = maxf(combined - delta, 0.0)
	if weapon_left > 0.0:
		weapon_left -= delta
		if weapon_left <= 0.0:
			clear_weapon()
	if amount > 0.0:
		time_left -= delta
		if time_left <= 0.0:
			clear()
