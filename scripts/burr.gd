class_name Burr
extends Enemy
## A small, aggressive, thorn-backed pouncer.
## It prowls until it sees him, then runs him down. Close up it crouches, which is the warning, and pounces.
## Every third pounce is a hard one: it glows yellow, crouches for longer, then leaps further and hits harder. His weapon
## won't stop that one, but the core will.
## Right next to him it bites instead. Either way it is left panting for a moment, which is the time to hit it.
## After a few quick hits it springs away, so he can't pin it down.
## The core can push it, lift it and throw it, and hitting a wall hard hurts it.

@export_group("Movement")
@export var chase_speed := 125.0
@export_group("Attacks")
@export var pounce_range := 88.0
@export var bite_range := 24.0
## The warning before each attack.
@export var pounce_windup := 0.4
@export var bite_windup := 0.24
## Every so many pounces is a hard one, with a longer warning and a longer leap. 0 means never.
@export var hard_every := 3
@export var hard_windup := 0.65
@export var hard_range := 125.0
## How long it pants afterwards.
@export var tired_time := 0.6

const POUNCE_TIME := 0.45

var _stride := 0.0
var _biting := false
var _hard := false
var _pounces := 0


func _setup() -> void:
	folder = "burr"
	weaknesses = {Elements.FIRE: 1.5, Elements.PLASMA: 1.5, Elements.SMOKE: 1.5}
	sheets = ["idle", "trot", "run", "alert", "windup", "leap", "bite", "recover", "hurt", "held", "death"]


func _steadfast() -> bool:
	return state == State.SPRING


func _think(delta: float) -> void:
	match state:
		State.ALERT:
			_slow(600.0, delta)
			if _time > 0.3:
				_go(State.CHASE)
		State.CHASE:
			_chase(delta)
		State.WINDUP:
			_slow(700.0, delta)
			if _time >= (bite_windup if _biting else hard_windup if _hard else pounce_windup):
				_attack()
		State.POUNCE:
			_strike(Rect2(-12, -17, 30, 17))
			if _hard and fmod(_time, 0.04) < delta:
				_specks.add(global_position + Vector2(randf_range(-10, 10), randf_range(-14, -3)), -velocity * 0.12, DANGER_COLOURS[Danger.YELLOW], 0.3, 0.0, 2.0)
			if is_on_floor() and _time > 0.1:
				_dust(6)
				_go(State.TIRED)
		State.BITE:
			_slow(500.0, delta)
			if _time < 0.12:
				_strike(Rect2(2, -18, 24, 17))
			elif _time > 0.24:
				_go(State.TIRED)
		State.TIRED:
			_slow(420.0, delta)
			if _time > tired_time * (0.7 if _biting else 1.8 if _hard else 1.0):
				_go(State.CHASE)
		State.SPRING:
			if is_on_floor() and _time > 0.1:
				_slow(900.0, delta)
				if _time > 0.5:
					_go(State.CHASE)


func _chase(delta: float) -> void:
	if _lost_him():
		_home = global_position
		_go(State.PROWL)
		return
	var away: Vector2 = _player.global_position - global_position
	if absf(away.x) > 6.0:
		facing = int(signf(away.x))
	if is_on_floor() and _time > 0.12:
		if absf(away.x) < bite_range and absf(away.y) < 20.0:
			_biting = true
			_hard = false
			_go(State.WINDUP)
			return
		var hard_next := hard_every > 0 and _pounces % hard_every == hard_every - 1
		if absf(away.x) < (hard_range if hard_next else pounce_range) and away.y > -90.0 and away.y < 40.0:
			_biting = false
			_hard = hard_next
			_pounces += 1
			if _hard:
				_threaten(State.WINDUP, Danger.YELLOW)
			else:
				_go(State.WINDUP)
			return
		if is_on_wall() and absf(away.x) > 20.0:
			# It jumps up things in its way.
			velocity.y = -290.0
	if absf(away.x) < 14.0 or not _can_go(facing, 90.0):
		_slow(700.0, delta)
	else:
		velocity.x = move_toward(velocity.x, facing * chase_speed, 620.0 * delta)


func _attack() -> void:
	_landed_blow = false
	if _biting:
		velocity.x = facing * 130.0
		_go(State.BITE)
		return
	# It aims at where he is now, and can't turn in the air.
	var away: Vector2 = _player.global_position - global_position if is_instance_valid(_player) else Vector2(60.0 * facing, 0)
	facing = int(signf(away.x + 0.01 * facing))
	velocity.x = facing * clampf(absf(away.x) / POUNCE_TIME * (1.45 if _hard else 1.25), 150.0, 400.0 if _hard else 290.0)
	velocity.y = clampf((minf(away.y, 0.0) - 0.5 * GRAVITY * POUNCE_TIME * POUNCE_TIME) / POUNCE_TIME, -400.0, -200.0)
	_dust(10 if _hard else 5)
	_carry_on(State.POUNCE)


func reset() -> void:
	super()
	_pounces = 0


func _recover() -> void:
	if _hits >= patience and is_instance_valid(_player):
		_hits = 0
		_face_him()
		velocity = Vector2(-facing * 190.0, -190.0)
		_dust(5)
		_go(State.SPRING)
	else:
		_go(State.CHASE)


func _pose(delta: float) -> Array:
	var sheet := "idle"
	var frame := int(_time * 5.0) % 4
	_stride = fmod(_stride + absf(velocity.x) * delta * 0.13, 6.0)
	var tilt := 0.0
	match state:
		State.PROWL, State.CHASE:
			if not is_on_floor():
				sheet = "leap"
				frame = 0 if velocity.y < 0.0 else 1
			elif absf(velocity.x) > 70.0:
				sheet = "run"
				frame = int(_stride)
			elif absf(velocity.x) > 8.0:
				sheet = "trot"
				frame = int(_stride * 2.0) % 6
		State.ALERT:
			sheet = "alert"
			frame = 0 if _time < 0.08 else 1
		State.WINDUP:
			sheet = "windup" if not _biting else "bite"
			frame = 0 if _biting else (0 if _time < 0.1 else 1)
		State.POUNCE:
			sheet = "leap"
			frame = 0 if velocity.y < 20.0 else 1
		State.BITE:
			sheet = "bite"
			frame = 1 if _time < 0.1 else 2
		State.TIRED:
			sheet = "recover"
			frame = int(_time * 6.0) % 2
		State.SPRING:
			sheet = "leap" if not is_on_floor() else "alert"
			frame = 1 if sheet == "alert" or velocity.y > 0.0 else 0
		State.STAGGER:
			sheet = "hurt"
			frame = 0
		State.FROZEN:
			sheet = "hurt"
			frame = 0
		State.ASLEEP:
			sheet = "death"
			frame = mini(int(_time / 0.25), 2)
		State.HELD:
			sheet = "held"
			frame = int(_time * 9.0) % 2
		State.THROWN:
			sheet = "hurt" if is_on_floor() else "held"
			frame = 0 if is_on_floor() else int(_time * 12.0) % 2
			if not is_on_floor():
				tilt = clampf(velocity.x / 400.0, -0.8, 0.8)
		State.DEAD:
			sheet = "death"
			frame = 0 if not is_on_floor() and _time < 0.5 else clampi(int(_time / 0.13), 0, 3)
	# It shivers as it gathers itself to pounce.
	# It trembles on the spot while it is stunned, too.
	var shiver := float(int(_time * 40.0) % 2) if (state == State.WINDUP and not _biting and _time > 0.15) or state == State.STAGGER else 0.0
	return [sheet, frame, 0, tilt, shiver]
