class_name Elements
## The kinds of energy he can absorb, what they combine into, and what happens when they hit something.
## Anything that reacts to them can have:
## - weakness(kind) -> float, which multiplies the damage
## - feel(kind), for what it does besides damage
## - energised(kind), for doors, torches and the like, which take no damage
## - chilled(), for loose things that frost can hold in place

# The four he can absorb.
const FIRE := &"fire"
const ELECTRIC := &"electric"
const FROST := &"frost"
const SPORES := &"spores"
# Two different ones together.
const PLASMA := &"plasma"
const WATER := &"water"
const SMOKE := &"smoke"
const STORM := &"storm"
const FLASH := &"flash"
const GROWTH := &"growth"

const ALL: Array[StringName] = [FIRE, ELECTRIC, FROST, SPORES, PLASMA, WATER, SMOKE, STORM, FLASH, GROWTH]
const MADE_FROM := {
	PLASMA: [FIRE, ELECTRIC], WATER: [FIRE, FROST], SMOKE: [FIRE, SPORES],
	STORM: [ELECTRIC, FROST], FLASH: [ELECTRIC, SPORES], GROWTH: [FROST, SPORES],
}
## How each one looks in the world.
const COLOURS := {
	FIRE: Color(1.0, 0.5, 0.14), ELECTRIC: Color(0.3, 0.72, 1.0), FROST: Color(0.55, 0.84, 1.0), SPORES: Color(0.45, 0.86, 0.3),
	PLASMA: Color(1.0, 0.16, 0.14), WATER: Color(0.2, 0.5, 0.95), SMOKE: Color(0.36, 0.34, 0.4), STORM: Color(0.6, 0.7, 1.0),
	FLASH: Color(1.0, 0.95, 0.62), GROWTH: Color(0.36, 0.72, 0.34),
}
## The hottest or palest part.
const BRIGHT := {
	FIRE: Color(1.0, 0.86, 0.42), ELECTRIC: Color(0.86, 0.97, 1.0), FROST: Color(0.92, 0.99, 1.0), SPORES: Color(0.84, 1.0, 0.56),
	PLASMA: Color(1.0, 0.86, 0.8), WATER: Color(0.72, 0.9, 1.0), SMOKE: Color(0.62, 0.6, 0.66), STORM: Color(1.0, 1.0, 1.0),
	FLASH: Color(1.0, 1.0, 1.0), GROWTH: Color(0.72, 0.95, 0.5),
}
## The icon's colours. The four are primary colours, and the rest are mixes of them. Only the icon uses these.
const ICONS := {
	FIRE: Color(0.95, 0.24, 0.2), ELECTRIC: Color(1.0, 0.86, 0.2), FROST: Color(0.28, 0.55, 1.0), SPORES: Color(0.3, 0.8, 0.32),
	PLASMA: Color(1.0, 0.55, 0.14), WATER: Color(0.66, 0.36, 0.95), SMOKE: Color(0.62, 0.42, 0.26), STORM: Color(0.95, 0.97, 1.0),
	FLASH: Color(0.74, 0.95, 0.24), GROWTH: Color(0.22, 0.8, 0.74),
}
## These come out for as long as he holds B, and use up one unit a second. The rest go off once for each unit.
const STREAMS: Array[StringName] = [FIRE, ELECTRIC, WATER]
## These go into his weapon. The rest go into him.
const IN_WEAPON: Array[StringName] = [FIRE, ELECTRIC, PLASMA, GROWTH]
## What sets living things alight, and what shocks machines.
const HOT: Array[StringName] = [FIRE, PLASMA, SMOKE]
const SHOCKING: Array[StringName] = [ELECTRIC, PLASMA, STORM]


## What two kinds make together, or nothing. Adding a part to something made from it changes nothing.
static func combine(first: StringName, second: StringName) -> StringName:
	for made: StringName in MADE_FROM:
		var parts: Array = MADE_FROM[made]
		if (first == made or first in parts) and (second == made or second in parts) and first != second:
			return made
	return &""


## Hits something with one of them. `from_core` also knocks it back. Either way it can stop a yellow attack.
static func strike(body: Node2D, direction: Vector2, power: float, kind: StringName, from_core: bool) -> void:
	if body.has_method(&"energised"):
		body.energised(kind)
		return
	if kind == FROST and body.has_method(&"chilled"):
		body.chilled()
		return
	if body.has_method(&"weakness"):
		# In halves, so the numbers stay easy to read.
		power = snappedf(power * body.weakness(kind), 0.5)
	if power > 0.0:
		if from_core and body.has_method(&"core_hurt"):
			body.core_hurt(power, direction)
		elif body.has_method(&"struck"):
			body.struck(direction, power)
	if body.has_method(&"feel"):
		body.feel(kind)


## Everything in a circle that energy can affect and that no wall hides, apart from `skip`.
static func around(on: Node2D, centre: Vector2, radius: float, skip: Array = []) -> Array[Node2D]:
	var circle := CircleShape2D.new()
	circle.radius = radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, centre)
	query.collision_mask = 1 | 2 | 4
	var space := on.get_world_2d().direct_space_state
	var found: Array[Node2D] = []
	for hit in space.intersect_shape(query, 48):
		var body: Node2D = hit.collider
		if body in skip or body in found or body.is_in_group(&"player"):
			continue
		if not (body.has_method(&"energised") or body.has_method(&"struck") or body.has_method(&"core_hurt")):
			continue
		# Solid props are their own wall, so they don't need to be checked.
		if body is Enemy or body is RigidBody2D:
			var ray := PhysicsRayQueryParameters2D.create(centre, body.global_position + Vector2(0, -8 if body is Enemy else 0), 1)
			var wall := space.intersect_ray(ray)
			if wall and not wall.collider.is_in_group(&"player"):
				continue
		found.append(body)
	return found
