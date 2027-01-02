class_name Enemy
extends CharacterBody2D
## What every enemy shares: health, senses, being stunned, being moved by the core, dying and being drawn.
## Each kind extends this, and fills in the functions under "For each kind to fill in".

signal died

@export var max_health := 14.0
@export var damage := 1.0
@export_group("Senses")
@export var sight := 190.0
## It gives up when he is further away than this.
@export var lose_sight := 340.0
@export_group("Movement")
@export var prowl_speed := 32.0
## How far either side of its start it wanders.
@export var roam := 60.0
@export_group("Being hit")
## How long a hit stuns it. It can't move or attack meanwhile.
@export var stun_time := 0.34
## How easily the core knocks it about. Lower is heavier. His weapon only stuns it.
@export var knock_share := 1.0
## Hits in quick succession before it does something about it.
@export var patience := 3
## The core level he needs to lift or throw it.
@export var core_needs := 1
@export_group("Testing")
## Seconds until it comes back. 0 means never.
@export var comes_back := 0.0

## Every state any enemy uses. The first few and the last few are handled here.
enum State { PROWL, ALERT, CHASE, WINDUP, POUNCE, BITE, TIRED, SPRING, STAGGER, HELD, THROWN, DEAD, AIM, FIRE, STEAM, OVERLOAD, BLAST, FROZEN, ASLEEP }

## Special attacks warn him with a colour. The redder, the worse. Ordinary attacks have none, and any hit stops them.
## Yellow: only the core stops it. He can dodge it, and absorb it if it is a shot.
## Orange: nothing stops it. He can dodge it.
## Red: nothing stops it and he can't dodge it. He has to get out of its reach.
enum Danger { NONE, YELLOW, ORANGE, RED }
const DANGER_COLOURS: Array[Color] = [Color.WHITE, Color(1.0, 0.9, 0.2), Color(1.0, 0.48, 0.05), Color(1.0, 0.1, 0.16)]
## How much harder than an ordinary attack each one hits.
const DANGER_DAMAGE: Array[float] = [1.0, 1.5, 2.0, 3.0]
## It starts with one quick flash for yellow, two for orange and three for red, so it doesn't rest on colour alone.
const FLASH_TIME := 0.16
## How long it is dazed when the core stops a yellow attack.
const DAZE_TIME := 1.0
## Burning does 1 damage every BURN_GAP. Being shocked adds SHOCK_TIME to a stun.
const BURN_TIME := 2.1
const BURN_GAP := 0.7
const SHOCK_TIME := 0.6
## Frost slows it to this share of its speed for a while. Hit again meanwhile, it freezes solid until something hits it.
const CHILL_PACE := 0.45
const CHILL_TIME := 4.0
const FREEZE_TIME := 3.0
## Enough spores and a living thing falls asleep. It wakes if it is hurt.
const SLEEP_TIME := 7.0
const ROOT_TIME := 4.0

const GRAVITY := 900.0
const DUST := Color(0.8, 0.86, 0.8, 0.85)
## Speed at which hitting a wall or floor starts to hurt it.
const CRASH_SPEED := 200.0

var state := State.PROWL
var health := 0.0
var facing := -1
## These are set by each kind in _setup.
var body_size := Vector2(22, 13)
var folder := ""
var sheets: Array = []
var frame_size := Vector2i(48, 32)
var rows := 1
## Living things burn. Machines are shocked. Each kind sets this, and how much more each kind of energy hurts it.
var living := true
var weaknesses := {}
var spray_color := Color(0.62, 0.42, 0.66, 0.9)

## The colour of the attack it is making.
var danger := Danger.NONE
var _danger_time := 0.0
var _daze := 0.0
## Seconds it will go on burning.
var _burning := 0.0
var _burn_timer := 0.0
## What kind of energy last hit it, and for how much longer that shows.
var _felt := &""
var _felt_time := 0.0

var _chill := 0.0
## How close it is to falling asleep, from 0 to 1.
var _drowsy := 0.0
var _rooted := 0.0

var _time := 0.0
var _landed_blow := false
var _flash := 0.0
var _outline := 0.0
var _hits := 0
var _calm := 0.0
var _straining := 0.0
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


# --- For each kind to fill in

## Sets its size, sprites and colours.
func _setup() -> void:
	pass


## Runs every physics frame, for the states that only this kind has.
func _think(_delta: float) -> void:
	pass


## What it does when a stun wears off.
func _recover() -> void:
	_go(State.CHASE)


## True while hits hurt it but can't stun it.
func _steadfast() -> bool:
	return false


func _on_death() -> void:
	pass


## The sheet, frame, row, tilt and sideways shake to draw.
func _pose(_delta: float) -> Array:
	return [sheets[0], 0, 0, 0.0, 0.0]


# --- Shared

## True while it has noticed him, so he keeps his weapon out.
func fighting() -> bool:
	return state not in [State.PROWL, State.DEAD, State.ASLEEP]


func _ready() -> void:
	add_to_group(&"enemies")
	_setup()
	_home = global_position
	health = max_health
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 4.0
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = body_size
	shape.position.y = -body_size.y / 2.0
	add_child(shape)
	_specks = Specks.new()
	_specks.z_index = -1
	add_child(_specks)
	for sheet: String in sheets:
		_textures[sheet] = load("res://assets/monsters/%s/%s.png" % [folder, sheet])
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
	_sprite.material.shader.code = "shader_type canvas_item;\nuniform float flash = 0.0;\nuniform vec3 tint = vec3(1.0, 0.35, 0.3);\nuniform float fade = 1.0;\nvoid fragment() { vec4 c = texture(TEXTURE, UV); COLOR = vec4(mix(c.rgb, tint, flash), c.a * fade); }"
	var marks := StatusMarks.new()
	marks.enemy = self
	add_child(marks)
	_air = CoreWarble.around(self, body_size.x + 2.0)
	_air.at = Vector2(0, -body_size.y * 0.7)


func _make_sprite() -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.offset = Vector2(-frame_size.x / 2.0, -frame_size.y)
	add_child(sprite)
	return sprite


func _find_player() -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player")
		if _player:
			# They pass through each other. Only its attacks touch him.
			add_collision_exception_with(_player)


## Any change of state ends a special attack, unless it is carried on.
func _go(next: State) -> void:
	state = next
	_time = 0.0
	danger = Danger.NONE


## The next part of the same special attack.
func _carry_on(next: State) -> void:
	var same := danger
	_go(next)
	danger = same


## Starts a special attack, with its warning.
func _threaten(next: State, level: Danger) -> void:
	_go(next)
	danger = level
	_danger_time = 0.0


func _danger_damage() -> float:
	return damage * DANGER_DAMAGE[danger]


## True while not even the core can stop it or move it.
func unstoppable() -> bool:
	return danger >= Danger.ORANGE


## The core stops a yellow attack, and leaves it dazed.
func _break_off() -> void:
	danger = Danger.NONE
	_daze = DAZE_TIME
	_hits = 0
	for i in 16:
		_specks.add(global_position + Vector2(0, -body_size.y * 0.6), Vector2.from_angle(randf() * TAU) * randf_range(40, 130), DANGER_COLOURS[Danger.YELLOW], 0.45, 0.0, 2.0)
	if is_instance_valid(_player):
		_player.get_node("Camera").shake(2.0)


## How fast its time goes. Being chilled slows everything it does.
func pace() -> float:
	return CHILL_PACE if _chill > 0.0 else 1.0


func _physics_process(delta: float) -> void:
	_find_player()
	_chill = maxf(_chill - delta, 0.0)
	_rooted = maxf(_rooted - delta, 0.0)
	_drowsy = maxf(_drowsy - delta * 0.12, 0.0)
	var slow := pace()
	delta *= slow
	_time += delta
	_flash = maxf(_flash - delta, 0.0)
	_calm = maxf(_calm - delta, 0.0)
	_straining = maxf(_straining - delta, 0.0)
	_danger_time += delta
	_burn(delta)
	if state == State.STAGGER:
		_daze = maxf(_daze - delta, 0.0)
	if _calm == 0.0:
		_hits = 0
	if state != State.HELD:
		velocity.y = minf(velocity.y + GRAVITY * delta, 420.0)
	match state:
		State.PROWL:
			_prowl(delta)
		State.STAGGER:
			if is_on_floor():
				_slow(500.0, delta)
			if _time > stun_time and _daze == 0.0 and is_on_floor():
				_recover()
		State.HELD:
			var wanted := ((_goal + Vector2(0, sin(_time * 3.0) * 2.0) - global_position) * 8.0).limit_length(200.0)
			velocity = velocity.lerp(wanted, 1.0 - exp(-14.0 * delta))
		State.THROWN:
			if is_on_floor() and _time > 0.1:
				_slow(420.0, delta)
				if absf(velocity.x) < 30.0 and _time > 0.35:
					_go(State.STAGGER)
		State.FROZEN:
			velocity.x = move_toward(velocity.x, 0.0, 200.0 * delta)
			if _time > FREEZE_TIME:
				_thaw()
				_go(State.STAGGER)
		State.ASLEEP:
			_slow(300.0, delta)
			if _time > SLEEP_TIME:
				_go(State.PROWL)
		State.DEAD:
			if is_on_floor():
				_slow(300.0, delta)
			_fade = clampf(2.4 - _time, 0.0, 1.0)
			if _time > 2.4 and comes_back > 0.0 and _time > 2.4 + comes_back:
				reset()
			elif _time > 2.4 and comes_back == 0.0 and get_parent().name != &"Pushables":
				queue_free()
		_:
			_think(delta)
	if _rooted > 0.0 and state != State.HELD and state != State.THROWN:
		# It can still attack, but not from anywhere else.
		velocity = Vector2(0.0, maxf(velocity.y, 0.0))
	var speed := velocity
	velocity *= slow
	move_and_slide()
	velocity /= slow
	if state == State.THROWN:
		_crash(speed)
	_show(delta)


# --- Senses and moving

func _sees_him() -> bool:
	if not is_instance_valid(_player) or _player.dead or _player.unseen():
		return false
	var away: Vector2 = _player.global_position - global_position
	if away.length() > sight or (away.x * facing < 0.0 and away.length() > 70.0):
		return false
	var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -10), _player.global_position + Vector2(0, -13), 1, [get_rid(), _player.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


## True once he has got away, or vanished.
func _lost_him() -> bool:
	return not is_instance_valid(_player) or _player.dead or _player.unseen() or global_position.distance_to(_player.global_position) > lose_sight


## Whether there is floor ahead, or only a short drop.
func _can_go(way: int, drop := 12.0) -> bool:
	var from := global_position + Vector2(way * 14.0, -4.0)
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, drop + 4.0), 1, [get_rid(), _player.get_rid()] if is_instance_valid(_player) else [get_rid()])
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _prowl(delta: float) -> void:
	if _sees_him():
		_face_him()
		_go(State.ALERT)
		return
	# It walks for a while, then stops to sniff.
	if fmod(_time, 3.6) < 2.2:
		if (global_position.x - _home.x) * facing > roam or is_on_wall() or not _can_go(facing):
			facing = -facing
		velocity.x = move_toward(velocity.x, facing * prowl_speed, 300.0 * delta)
	else:
		_slow(300.0, delta)


## Hurts him if he is inside the area, which is given facing right. Each attack only gets one try, even if he dodges it.
func _strike(area: Rect2) -> void:
	if _landed_blow or not is_instance_valid(_player):
		return
	if facing < 0:
		area.position.x = -area.end.x
	area.position += global_position
	if area.intersects(_player.body_area()):
		_landed_blow = true
		_player.take_hit(global_position, _danger_damage(), danger == Danger.RED, self)


func _slow(rate: float, delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, rate * delta)


func _face_him() -> void:
	if is_instance_valid(_player):
		facing = int(signf(_player.global_position.x - global_position.x + 0.01 * facing))


# --- What happens to it

func struck(direction: Vector2, power: float) -> void:
	_lose(power, Vector2.ZERO, direction)


## How much harder a kind of energy hits it.
func weakness(kind: StringName) -> float:
	return weaknesses.get(kind, 1.0)


## What a kind of energy does besides its damage.
func feel(kind: StringName) -> void:
	if state == State.DEAD:
		return
	_felt = kind
	_felt_time = 0.5
	if kind in Elements.HOT:
		# Heat thaws it.
		_chill = 0.0
		if living:
			_burning = BURN_TIME
			_burn_timer = BURN_GAP
	if kind in Elements.SHOCKING and not living and state == State.STAGGER:
		_daze = maxf(_daze, SHOCK_TIME)
	match kind:
		Elements.FROST:
			chill()
		Elements.WATER:
			_burning = 0.0
		Elements.GROWTH:
			if not unstoppable():
				_rooted = ROOT_TIME


## The core stops a yellow attack, whatever kind of energy it carries.
func interrupt() -> void:
	if danger == Danger.YELLOW:
		_break_off()
		_go(State.STAGGER)


## Once slows it. Again while it is still slow freezes it.
func chill() -> void:
	if state == State.DEAD:
		return
	_burning = 0.0
	if _chill > 0.0 and _chill < CHILL_TIME - 0.15 and state != State.FROZEN and not unstoppable():
		velocity = Vector2(0.0, maxf(velocity.y, 0.0))
		_go(State.FROZEN)
	_chill = CHILL_TIME


func _thaw() -> void:
	_chill = 0.0
	for i in 16:
		_specks.add(global_position + Vector2(randf_range(-0.5, 0.5) * body_size.x, -randf() * body_size.y), Vector2.from_angle(randf() * TAU) * randf_range(30, 110), Elements.BRIGHT[Elements.FROST], 0.5, 0.0, 2.0)


## Spores. Machines don't breathe.
func drowse(amount: float) -> bool:
	if not living or state == State.DEAD or state == State.ASLEEP or unstoppable():
		return false
	_drowsy += amount
	if _drowsy >= 1.0:
		_drowsy = 0.0
		_burning = 0.0
		_hits = 0
		_go(State.ASLEEP)
	return true


## A jet of water pushes it along.
func washed(way: Vector2, delta: float) -> void:
	if state == State.DEAD or state == State.HELD or unstoppable():
		return
	velocity.x = move_toward(velocity.x, way.x * (80.0 if too_strong() else 190.0) * knock_share, 2600.0 * delta)


## Leaves it reeling for a while. Not even this stops an orange or red attack.
func stun(seconds: float) -> void:
	if state == State.DEAD or state == State.HELD or unstoppable():
		return
	_go(State.STAGGER)
	_daze = maxf(_daze, seconds)


func _burn(delta: float) -> void:
	_felt_time = maxf(_felt_time - delta, 0.0)
	if _burning > 0.0 and state != State.DEAD:
		_burning -= delta
		_burn_timer -= delta
		_felt_time = maxf(_felt_time, 0.1)
		if _burn_timer <= 0.0:
			_burn_timer = BURN_GAP
			health -= 1.0
			HitNumber.pop(self, 1.0, body_size.y + 13.0)
			if health <= 0.0:
				_burning = 0.0
				_die()
	if _felt_time > 0.0 and _felt != &"" and randf() < delta * 40.0:
		_specks.add(global_position + Vector2(randf_range(-0.5, 0.5) * body_size.x, -randf() * body_size.y), Vector2(randf_range(-14, 14), randf_range(-46, -12)) if living else Vector2.from_angle(randf() * TAU) * randf_range(20, 70), Elements.COLOURS[_felt], 0.4, 0.0, 2.0)


func core_hurt(power: float, direction: Vector2) -> void:
	var knock := direction * (90.0 + 30.0 * power) + Vector2(0, -60.0)
	_lose(power, knock * (0.25 if too_strong() else 1.0), direction)


## `knock` throws it. Zero stops it where it is. `spray` is the way the specks fly.
func _lose(power: float, knock: Vector2, spray: Vector2) -> void:
	if state == State.DEAD:
		return
	if state == State.FROZEN:
		_thaw()
		_go(State.STAGGER)
	elif state == State.ASLEEP:
		_go(State.STAGGER)
	health -= power
	_flash = 0.16
	_hits += 1
	_calm = 1.4
	HitNumber.pop(self, power, body_size.y + 13.0)
	for i in 6:
		_specks.add(global_position + Vector2(0, -body_size.y * 0.6), (spray + Vector2.from_angle(randf() * TAU) * 0.7) * randf_range(30, 110), spray_color, 0.4, 0.0, 2.0)
	# Only the core knocks it back.
	if knock != Vector2.ZERO and danger == Danger.YELLOW:
		_break_off()
	if knock != Vector2.ZERO and state != State.HELD and not unstoppable():
		velocity = knock * knock_share
	_face_him()
	if health <= 0.0:
		_die()
	elif state != State.HELD and state != State.THROWN and not _steadfast() and danger == Danger.NONE and _hits <= patience:
		# Past its patience, more hits still hurt but no longer hold it there.
		if knock == Vector2.ZERO:
			velocity = Vector2(0.0, maxf(velocity.y, 0.0))
		_go(State.STAGGER)


func _die() -> void:
	core_outline(0.0)
	_go(State.DEAD)
	_chill = 0.0
	_rooted = 0.0
	died.emit()
	if is_instance_valid(_player):
		_player.gimer.gain(_player.gimer.defeat_gain)
	_on_death()


func core_outline(strength: float) -> void:
	_outline = strength if state != State.DEAD else 0.0


## True when his core is not strong enough yet to lift or throw it.
func too_strong() -> bool:
	return is_instance_valid(_player) and _player.power.core_level < core_needs


## The core takes hold, but can't lift it. It strains against it on the spot, which stops what it was doing.
func core_resist(shove := Vector2.ZERO) -> void:
	if state == State.DEAD:
		return
	_straining = 0.45
	_dust(3)
	if danger == Danger.YELLOW:
		_break_off()
	if not _steadfast() and not unstoppable():
		_go(State.STAGGER)
		velocity = Vector2(shove.x, minf(velocity.y, 0.0))


## It wriggles out of his hold.
func core_break_free() -> void:
	if state == State.HELD:
		_crashed = true
		_dust(4)
		velocity = Vector2(0, -60)
		_go(State.THROWN)


func core_pushed(direction: Vector2, speed: float) -> void:
	core_thrown(direction * speed + Vector2(0, -speed * 0.25), null)


func core_hold(_by: PhysicsBody2D) -> void:
	if state == State.DEAD:
		return
	if danger == Danger.YELLOW:
		_break_off()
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
	if too_strong() or unstoppable():
		# It only gives a little ground.
		core_resist(new_velocity * 0.22)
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
	_daze = 0.0
	_burning = 0.0
	_chill = 0.0
	_drowsy = 0.0
	_rooted = 0.0
	_go(State.PROWL)


# --- Drawing

func _dust(count: int) -> void:
	for i in count:
		_specks.add(global_position + Vector2(randf_range(-10, 10), -1), Vector2(randf_range(-60, 60), randf_range(-50, -10)), DUST, 0.4, 0.0, 2.0)


func _show(delta: float) -> void:
	var pose := _pose(delta)
	var texture: Texture2D = _textures[pose[0]]
	var columns := texture.get_width() / frame_size.x
	for sprite: Sprite2D in _edges + [_sprite]:
		sprite.texture = texture
		sprite.hframes = columns
		sprite.vframes = rows
		sprite.frame_coords = Vector2i(mini(pose[1], columns - 1), pose[2])
		sprite.flip_h = facing < 0
		sprite.rotation = pose[3]
	_sprite.position.x = pose[4]
	var edge_colour := Color(1, 1, 1, _outline * 0.75)
	var flash := 0.75 if _flash > 0.0 else 0.0
	var tint := Color(1.0, 0.35, 0.3)
	if danger != Danger.NONE:
		edge_colour = Color(DANGER_COLOURS[danger], 0.85 + 0.15 * sin(_danger_time * 22.0))
		if _flash <= 0.0:
			tint = DANGER_COLOURS[danger]
			var flashing := _danger_time < FLASH_TIME * danger and fmod(_danger_time, FLASH_TIME) < FLASH_TIME * 0.55
			flash = 0.9 if flashing else 0.22
	if _chill > 0.0 and _flash <= 0.0 and danger == Danger.NONE:
		tint = Elements.COLOURS[Elements.FROST]
		flash = 0.6 if state == State.FROZEN else 0.38
	for edge in _edges:
		edge.visible = edge_colour.a > 0.0
	_edges[0].material.set_shader_parameter("tint", edge_colour)
	_sprite.material.set_shader_parameter("flash", flash)
	_sprite.material.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	_sprite.material.set_shader_parameter("fade", _fade)
	_air.show_for(state == State.HELD or _straining > 0.0 or (state == State.THROWN and velocity.length() > 90.0), delta)
