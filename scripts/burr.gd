class_name Burr
extends CharacterBody2D
## A small, aggressive, thorn-backed pouncer.
## It prowls until it sees him, then runs him down. Close up it crouches, which is the warning, and pounces.
## Right next to him it bites instead. Either way it is left panting for a moment, which is the time to hit it.
## After a few quick hits it springs away, so he can't pin it down.
## The core can push it, lift it and throw it, and hitting a wall hard hurts it.

signal died

@export var max_health := 14.0
@export var damage := 1.0
@export_group("Senses")
@export var sight := 190.0
## It gives up when he is further away than this.
@export var lose_sight := 340.0
@export_group("Movement")
@export var prowl_speed := 32.0
@export var chase_speed := 125.0
## How far either side of its start it wanders.
@export var roam := 60.0
@export_group("Attacks")
@export var pounce_range := 88.0
@export var bite_range := 24.0
## The warning before each attack.
@export var pounce_windup := 0.4
@export var bite_windup := 0.24
## How long it pants afterwards.
@export var tired_time := 0.6
@export_group("Being hit")
## How long a hit stuns it. It can't move or attack meanwhile.
@export var stun_time := 0.34
## How easily the core knocks it about. Lower is heavier. His weapon only stuns it.
@export var knock_share := 1.0
## Hits in quick succession before it springs away.
@export var patience := 3
@export_group("Testing")
## Seconds until it comes back. 0 means never.
@export var comes_back := 0.0

enum State { PROWL, ALERT, CHASE, WINDUP, POUNCE, BITE, TIRED, SPRING, STAGGER, HELD, THROWN, DEAD }

const GRAVITY := 900.0
const POUNCE_TIME := 0.45
const SHEETS := ["idle", "trot", "run", "alert", "windup", "leap", "bite", "recover", "hurt", "held", "death"]
const BODY := Vector2(22, 13)
const DUST := Color(0.8, 0.86, 0.8, 0.85)
const BLOOD := Color(0.62, 0.42, 0.66, 0.9)
## Speed at which hitting a wall or floor starts to hurt it.
const CRASH_SPEED := 200.0

var state := State.PROWL
var health := 0.0
var facing := -1
var _time := 0.0
var _stride := 0.0
var _biting := false
var _landed_blow := false
var _flash := 0.0
var _outline := 0.0
var _hits := 0
var _calm := 0.0
var _goal := Vector2.ZERO
var _crashed := false
var _home := Vector2.ZERO
var _fade := 1.0
var _sprite: Sprite2D
var _edges: Array[Sprite2D] = []
var _textures := {}
var _air: CoreWarble
var _specks: Specks
var _player: CharacterBody2D


func _ready() -> void:
	_home = global_position
	health = max_health
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 4.0
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = BODY
	shape.position.y = -BODY.y / 2.0
	add_child(shape)
	_specks = Specks.new()
	_specks.z_index = -1
	add_child(_specks)
	for sheet: String in SHEETS:
		_textures[sheet] = load("res://assets/monsters/burr/%s.png" % sheet)
	# Four copies nudged by a pixel make the outline when the core can reach it.
	var flat := ShaderMaterial.new()
	flat.shader = Shader.new()
	flat.shader.code = "shader_type canvas_item;\nuniform vec4 tint = vec4(1.0);\nvoid fragment() { COLOR = vec4(tint.rgb, texture(TEXTURE, UV).a * tint.a); }"
	for nudge: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var edge := _make_sprite()
		edge.material = flat
		edge.position = nudge
		_edges.append(edge)
	_sprite = _make_sprite()
	_sprite.material = ShaderMaterial.new()
	_sprite.material.shader = Shader.new()
	_sprite.material.shader.code = "shader_type canvas_item;\nuniform float flash = 0.0;\nuniform float fade = 1.0;\nvoid fragment() { vec4 c = texture(TEXTURE, UV); COLOR = vec4(mix(c.rgb, vec3(1.0, 0.35, 0.3), flash), c.a * fade); }"
	_air = CoreWarble.around(self, 24.0)
	_air.at = Vector2(0, -9)


func _make_sprite() -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.offset = Vector2(-24, -32)
	add_child(sprite)
	return sprite


func _find_player() -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player")
		if _player:
			# They pass through each other. Only its attacks touch him.
			add_collision_exception_with(_player)


func _go(next: State) -> void:
	state = next
	_time = 0.0


func _physics_process(delta: float) -> void:
	_find_player()
	_time += delta
	_flash = maxf(_flash - delta, 0.0)
	_calm = maxf(_calm - delta, 0.0)
	if _calm == 0.0:
		_hits = 0
	if state != State.HELD:
		velocity.y = minf(velocity.y + GRAVITY * delta, 420.0)
	match state:
		State.PROWL:
			_prowl(delta)
		State.ALERT:
			_slow(600.0, delta)
			if _time > 0.3:
				_go(State.CHASE)
		State.CHASE:
			_chase(delta)
		State.WINDUP:
			_slow(700.0, delta)
			if _time >= (bite_windup if _biting else pounce_windup):
				_attack()
		State.POUNCE:
			_strike(Rect2(-12, -17, 30, 17))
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
			if _time > tired_time * (0.7 if _biting else 1.0):
				_go(State.CHASE)
		State.SPRING:
			if is_on_floor() and _time > 0.1:
				_slow(900.0, delta)
				if _time > 0.5:
					_go(State.CHASE)
		State.STAGGER:
			if is_on_floor():
				_slow(500.0, delta)
			if _time > stun_time and is_on_floor():
				_recover()
		State.HELD:
			var wanted := ((_goal + Vector2(0, sin(_time * 3.0) * 2.0) - global_position) * 8.0).limit_length(200.0)
			velocity = velocity.lerp(wanted, 1.0 - exp(-14.0 * delta))
		State.THROWN:
			if is_on_floor() and _time > 0.1:
				_slow(420.0, delta)
				if absf(velocity.x) < 30.0 and _time > 0.35:
					_go(State.STAGGER)
		State.DEAD:
			if is_on_floor():
				_slow(300.0, delta)
			_fade = clampf(2.4 - _time, 0.0, 1.0)
			if _time > 2.4 and comes_back > 0.0 and _time > 2.4 + comes_back:
				reset()
			elif _time > 2.4 and comes_back == 0.0 and get_parent().name != &"Pushables":
				queue_free()
	var speed := velocity
	move_and_slide()
	if state == State.THROWN:
		_crash(speed)
	_show(delta)


# --- What it does

func _sees_him() -> bool:
	if not is_instance_valid(_player) or _player.dead:
		return false
	var away: Vector2 = _player.global_position - global_position
	if away.length() > sight or (away.x * facing < 0.0 and away.length() > 70.0):
		return false
	var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -10), _player.global_position + Vector2(0, -13), 1, [get_rid(), _player.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


## Whether there is floor ahead, or only a short drop.
func _can_go(way: int, drop := 12.0) -> bool:
	var from := global_position + Vector2(way * 14.0, -4.0)
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, drop + 4.0), 1, [get_rid(), _player.get_rid()] if is_instance_valid(_player) else [get_rid()])
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _prowl(delta: float) -> void:
	if _sees_him():
		facing = int(signf(_player.global_position.x - global_position.x + 0.01))
		_go(State.ALERT)
		return
	# It walks for a while, then stops to sniff.
	if fmod(_time, 3.6) < 2.2:
		if (global_position.x - _home.x) * facing > roam or is_on_wall() or not _can_go(facing):
			facing = -facing
		velocity.x = move_toward(velocity.x, facing * prowl_speed, 300.0 * delta)
	else:
		_slow(300.0, delta)


func _chase(delta: float) -> void:
	if not is_instance_valid(_player) or _player.dead or global_position.distance_to(_player.global_position) > lose_sight:
		_home = global_position
		_go(State.PROWL)
		return
	var away: Vector2 = _player.global_position - global_position
	if absf(away.x) > 6.0:
		facing = int(signf(away.x))
	if is_on_floor() and _time > 0.12:
		if absf(away.x) < bite_range and absf(away.y) < 20.0:
			_biting = true
			_go(State.WINDUP)
			return
		if absf(away.x) < pounce_range and away.y > -90.0 and away.y < 40.0:
			_biting = false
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
	velocity.x = facing * clampf(absf(away.x) / POUNCE_TIME * 1.25, 150.0, 290.0)
	velocity.y = clampf((minf(away.y, 0.0) - 0.5 * GRAVITY * POUNCE_TIME * POUNCE_TIME) / POUNCE_TIME, -400.0, -200.0)
	_dust(5)
	_go(State.POUNCE)


## Hurts him if he is inside the area, which is given facing right. Each attack only gets one try, even if he dodges it.
func _strike(area: Rect2) -> void:
	if _landed_blow or not is_instance_valid(_player):
		return
	if facing < 0:
		area.position.x = -area.end.x
	area.position += global_position
	if area.intersects(_player.body_area()):
		_landed_blow = true
		_player.take_hit(global_position, damage)


func _recover() -> void:
	if _hits >= patience and is_instance_valid(_player):
		_hits = 0
		facing = int(signf(_player.global_position.x - global_position.x + 0.01))
		velocity = Vector2(-facing * 190.0, -190.0)
		_dust(5)
		_go(State.SPRING)
	else:
		_go(State.CHASE)


func _slow(rate: float, delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, rate * delta)


# --- What happens to it

func struck(direction: Vector2, power: float) -> void:
	_lose(power, Vector2.ZERO, direction)


func core_hurt(power: float, direction: Vector2) -> void:
	_lose(power, direction * (90.0 + 30.0 * power) + Vector2(0, -60.0), direction)


## `knock` throws it. Zero stops it where it is. `spray` is the way the specks fly.
func _lose(power: float, knock: Vector2, spray: Vector2) -> void:
	if state == State.DEAD:
		return
	health -= power
	_flash = 0.16
	_hits += 1
	_calm = 1.4
	HitNumber.pop(self, power, 26.0)
	for i in 6:
		_specks.add(global_position + Vector2(0, -9), (spray + Vector2.from_angle(randf() * TAU) * 0.7) * randf_range(30, 110), BLOOD, 0.4, 0.0, 2.0)
	if knock != Vector2.ZERO and state != State.HELD:
		velocity = knock * knock_share
	if is_instance_valid(_player):
		facing = int(signf(_player.global_position.x - global_position.x + 0.01))
	if health <= 0.0:
		_die()
	elif state != State.HELD and state != State.THROWN and state != State.SPRING and _hits <= patience:
		# Past its patience, more hits still hurt but no longer hold it there.
		if knock == Vector2.ZERO:
			velocity = Vector2(0.0, maxf(velocity.y, 0.0))
		_go(State.STAGGER)


func _die() -> void:
	core_outline(0.0)
	_go(State.DEAD)
	died.emit()
	if is_instance_valid(_player):
		_player.gimer.gain(_player.gimer.defeat_gain)


func core_outline(strength: float) -> void:
	_outline = strength if state != State.DEAD else 0.0


func core_pushed(direction: Vector2, speed: float) -> void:
	core_thrown(direction * speed + Vector2(0, -speed * 0.25), null)


func core_hold(_by: PhysicsBody2D) -> void:
	if state == State.DEAD:
		return
	_goal = global_position + Vector2(0, -4.0 if not is_on_floor() else -30.0)
	_go(State.HELD)


func core_drop() -> void:
	if state == State.HELD:
		_crashed = true
		_go(State.THROWN)


func core_thrown(new_velocity: Vector2, _by: PhysicsBody2D) -> void:
	if state == State.DEAD:
		velocity = new_velocity * 0.5
		return
	velocity = new_velocity * 0.8 * knock_share
	_crashed = false
	_go(State.THROWN)


## Hitting something hard hurts it, once for each throw.
func _crash(speed: Vector2) -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var into := -speed.dot(hit.get_normal())
		if into > CRASH_SPEED and not _crashed:
			_crashed = true
			_dust(8)
			_lose(clampf(roundf(into / 90.0), 1.0, 6.0), hit.get_normal() * into * 0.35 + Vector2(0, -60.0), hit.get_normal())
			return


func reset() -> void:
	global_position = _home
	velocity = Vector2.ZERO
	health = max_health
	_fade = 1.0
	_hits = 0
	_go(State.PROWL)


# --- Drawing

func _dust(count: int) -> void:
	for i in count:
		_specks.add(global_position + Vector2(randf_range(-10, 10), -1), Vector2(randf_range(-60, 60), randf_range(-50, -10)), DUST, 0.4, 0.0, 2.0)


func _show(delta: float) -> void:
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
	var texture: Texture2D = _textures[sheet]
	# It shivers as it gathers itself to pounce.
	# It trembles on the spot while it is stunned, too.
	var shiver := float(int(_time * 40.0) % 2) if (state == State.WINDUP and not _biting and _time > 0.15) or state == State.STAGGER else 0.0
	for sprite: Sprite2D in _edges + [_sprite]:
		sprite.texture = texture
		sprite.hframes = texture.get_width() / 48
		sprite.frame = mini(frame, sprite.hframes - 1)
		sprite.flip_h = facing < 0
		sprite.rotation = tilt
	_sprite.position.x = shiver
	for edge in _edges:
		edge.visible = _outline > 0.0
	_edges[0].material.set_shader_parameter("tint", Color(1, 1, 1, _outline * 0.75))
	_sprite.material.set_shader_parameter("flash", 0.75 if _flash > 0.0 else 0.0)
	_sprite.material.set_shader_parameter("fade", _fade)
	_air.show_for(state == State.HELD or (state == State.THROWN and velocity.length() > 90.0), delta)
