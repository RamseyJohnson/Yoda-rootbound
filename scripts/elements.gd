class_name Elements
## The kinds of energy he can absorb, what they combine into, and what happens when they hit something.
## Anything that reacts to them can have:
## - weakness(kind) -> float, which multiplies the damage
## - feel(kind), for what it does besides damage
## - energised(kind), for doors, torches and the like, which take no damage

const FIRE := &"fire"
const ELECTRIC := &"electric"
## Fire and electricity together. It cuts straight through enemies, and through sealed doors.
const PLASMA := &"plasma"

const COLOURS := {FIRE: Color(1.0, 0.5, 0.14), ELECTRIC: Color(0.3, 0.72, 1.0), PLASMA: Color(0.78, 0.3, 1.0)}
## The hottest part.
const BRIGHT := {FIRE: Color(1.0, 0.86, 0.42), ELECTRIC: Color(0.86, 0.97, 1.0), PLASMA: Color(1.0, 0.84, 1.0)}
## Each combination, and what it is made from. Add new ones here.
const MADE_FROM := {PLASMA: [FIRE, ELECTRIC]}
## What he shoots: speed, power, and whether it goes through enemies.
const SHOTS := {
	FIRE: {speed = 330.0, power = 2.0, pierces = false},
	ELECTRIC: {speed = 430.0, power = 2.0, pierces = false},
	PLASMA: {speed = 480.0, power = 3.0, pierces = true},
}


## What two kinds make together, or nothing. Adding a part to something made from it changes nothing.
static func combine(first: StringName, second: StringName) -> StringName:
	for made: StringName in MADE_FROM:
		var parts: Array = MADE_FROM[made]
		if (first == made or first in parts) and (second == made or second in parts) and first != second:
			return made
	return &""


## Hits something with one of them. `from_core` also knocks it back and can stop a yellow attack.
static func strike(body: Node2D, direction: Vector2, power: float, kind: StringName, from_core: bool) -> void:
	if body.has_method(&"energised"):
		body.energised(kind)
		return
	if body.has_method(&"weakness"):
		# In halves, so the numbers stay easy to read.
		power = snappedf(power * body.weakness(kind), 0.5)
	if from_core and body.has_method(&"core_hurt"):
		body.core_hurt(power, direction)
	elif body.has_method(&"struck"):
		body.struck(direction, power)
	if body.has_method(&"feel"):
		body.feel(kind)
