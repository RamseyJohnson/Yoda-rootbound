extends Node
## Healing. It needs the gimer stick, which he finds later on. The plain one he starts with can't do it.
## The gimer stick is cut from a gimer bush, whose wood is full of goodness and regrows even after it is cut.
## Holding the button makes him bite it. That needs a full gimer gauge, empties it, and gives back health.
## If he is hurt or lets go early, he keeps the gimer.

@export var max_gimer := 100.0
## Gimer that regrows per second.
@export var regrowth := 2.5
## How long he has to hold the button.
@export var bite_time := 2.0
@export var heal_points := 3
## Gimer for each shot he absorbs, and for each enemy he defeats.
@export var absorb_gain := 12.0
@export var defeat_gain := 25.0

const LEAF := Color(0.5, 0.92, 0.42, 0.95)
const PALE := Color(0.93, 0.97, 0.9, 0.9)
## Where the stick is when he bites it, measured from his feet.
const MOUTH := Vector2(0, -22)
## Time between the points of health coming back, and how long he takes to lower the stick.
const POINT_GAP := 0.16
const FINISH := 0.4

var gimer := 0.0
var denied := 0.0
## Seconds he has been biting. 0 when he is not.
var bitten := 0.0
var _finishing := 0.0
var _points := 0
var _point_timer := 0.0
var _speck_timer := 0.0
var _air: CoreWarble

@onready var player: CharacterBody2D = get_parent()


func _ready() -> void:
	refill()
	_air = CoreWarble.around(player, 46.0, self)
	_air.at = Vector2(0, -17)
	# It bends around him, and leaves him clear to see.
	_air.keep_still(0.42)


func refill() -> void:
	gimer = max_gimer
	denied = 0.0


func share() -> float:
	return clampf(gimer / max_gimer, 0.0, 1.0)


func full() -> bool:
	return gimer >= max_gimer


func gain(amount: float) -> void:
	gimer = minf(gimer + amount, max_gimer)


func busy() -> bool:
	return bitten > 0.0 or _finishing > 0.0


func bite_share() -> float:
	return clampf(bitten / bite_time, 0.0, 1.0)


func cancel() -> void:
	bitten = 0.0
	_finishing = 0.0


## Called by the player every physics frame. `free` is whether he could stop and do this.
func tick(free: bool, on_floor: bool, delta: float) -> void:
	denied = maxf(denied - delta, 0.0)
	gain(regrowth * delta)
	_give_points(delta)
	_finishing = maxf(_finishing - delta, 0.0)
	if bitten > 0.0:
		if not on_floor or not Input.is_action_pressed(&"heal"):
			cancel()
		else:
			bitten += delta
			_draw_in(delta)
			if bitten >= bite_time:
				_heal()
	elif free and on_floor and not busy() and player.weapon.heals() and Input.is_action_just_pressed(&"heal"):
		if not full() or player.health.full():
			denied = 0.4
		else:
			bitten = delta
			player.armed = true
			# He isn't going to bite it while it is on fire.
			if player.stored.in_weapon() != &"":
				player.stored.clear_weapon()
	_air.strength = lerpf(0.5, 2.2, bite_share())
	_air.pull = 1.2 * bite_share()
	_air.show_for(bitten > 0.0, delta)


func _heal() -> void:
	bitten = 0.0
	gimer = 0.0
	_finishing = FINISH
	_points = heal_points
	_point_timer = 0.0
	for i in 22:
		player.specks.add(player.global_position + MOUTH, Vector2.from_angle(randf() * TAU) * randf_range(30, 130), LEAF if i % 3 else PALE, 0.6, 0.0, 2.0)


## The points come back one after another, so each can be seen.
func _give_points(delta: float) -> void:
	if _points == 0:
		return
	_point_timer -= delta
	if _point_timer <= 0.0:
		_point_timer = POINT_GAP
		_points -= 1
		player.health.gain(1.0)


## Specks rush in to the stick, more and faster as it goes on.
func _draw_in(delta: float) -> void:
	_speck_timer -= delta
	if _speck_timer <= 0.0:
		_speck_timer = lerpf(0.05, 0.008, bite_share())
		player.specks.draw_in(player.global_position + MOUTH, randf_range(18.0, lerpf(30.0, 52.0, bite_share())), LEAF if randf() < 0.7 else PALE)


## Frame of the biting animation.
func frame() -> int:
	if _finishing > 0.0:
		return 4
	if bitten < 0.12:
		return 0
	if bitten < 0.28:
		return 1
	# He chews faster towards the end.
	return 2 + int(bitten * lerpf(3.0, 7.0, bite_share())) % 2
