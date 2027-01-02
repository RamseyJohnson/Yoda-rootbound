class_name Travel
extends Node
## Ways of getting about that aren't on foot: swimming, climbing vines, and swinging from a hook on the vine whip.

enum Mode { NONE, SWIM, CLIMB, SWING }

@export_group("Swimming")
@export var swim_speed := 74.0
@export var rise_speed := 26.0
@export var stroke := 140.0
## With the flow power-up he swims in any direction, and leaps out of the water.
@export var flow_speed := 200.0
@export var flow_leap := 1.75
@export_group("Climbing")
@export var climb_speed := 92.0
@export var slide_speed := 135.0
@export_group("Swinging")
@export var hook_reach := 135.0
@export var swing_gravity := 880.0
## How hard leaning pumps the swing.
@export var pump := 330.0
@export var longest := 92.0
@export var shortest := 30.0
@export var reel_speed := 75.0
@export var top_speed := 400.0
## Upward push when he leaves with a jump.
@export var leave_jump := 170.0

## Where he holds on, above his feet.
const GRIP := Vector2(0, -17)
## How deep he sits in the water.
const CHEST := 15.0

var mode := Mode.NONE
var hook: VineHook
var length := 0.0
var pool: Pool
var vine: Vine
var _wait := 0.0
var _stroke_wait := 0.0
var _stride := 0.0
## Which hook he would take hold of.
var _nearest: VineHook

@onready var player: CharacterBody2D = get_parent()


func busy() -> bool:
	return mode != Mode.NONE


func let_go() -> void:
	mode = Mode.NONE
	hook = null
	vine = null


func _flowing() -> bool:
	return player.power_ups.on(Elements.WATER)


## Called by the player every physics frame, before he moves. `free` is whether nothing else has hold of him.
func tick(free: bool, delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	_stroke_wait = maxf(_stroke_wait - delta, 0.0)
	_mark_hook()
	if mode == Mode.SWING:
		if not is_instance_valid(hook) or not free:
			let_go()
		elif not Input.is_action_pressed(&"attack") or player.wants_to_jump():
			_leave_swing()
		return
	pool = _pool_at(player.global_position + Vector2(0, -CHEST))
	var stick: Vector2 = player._stick()
	if mode == Mode.CLIMB:
		if not is_instance_valid(vine) or not vine.within_reach(player.global_position + Vector2(0, -12)) or not free:
			let_go()
		elif player.wants_to_jump():
			let_go()
			_wait = 0.28
			player.velocity = Vector2.ZERO
			player._jump(signf(stick.x) if absf(stick.x) > 0.3 else 0.0)
			player.velocity.x = signf(stick.x) * player.run_speed if absf(stick.x) > 0.3 else 0.0
		elif player.is_on_floor() and stick.y > -0.3:
			let_go()
		return
	if pool:
		if mode != Mode.SWIM:
			pool.splash(player.global_position.x, 12)
			player.velocity.y *= 0.4
		mode = Mode.SWIM
		player._refresh_air_moves()
		return
	if mode == Mode.SWIM:
		mode = Mode.NONE
		if _flowing() and player.velocity.y < -60.0:
			# Out he leaps.
			player.velocity.y *= flow_leap
			player._first_jump = false
			player._air_animation = &"runjump"
	if free and _wait == 0.0 and stick.y < -0.6:
		for found: Vine in get_tree().get_nodes_in_group(&"vines"):
			if found.within_reach(player.global_position + Vector2(0, -12)):
				mode = Mode.CLIMB
				vine = found
				player.velocity = Vector2.ZERO
				player._refresh_air_moves()
				return


## Moves him, in place of running and falling.
func move(delta: float) -> void:
	match mode:
		Mode.SWIM:
			_swim(delta)
		Mode.CLIMB:
			_climb(delta)
		Mode.SWING:
			_swing(delta)


func _pool_at(point: Vector2) -> Pool:
	for found: Pool in get_tree().get_nodes_in_group(&"pools"):
		if found.has(point):
			return found
	return null


func _swim(delta: float) -> void:
	var stick: Vector2 = player._stick()
	if absf(stick.x) > 0.2 and not player.melee.active:
		player.facing = int(signf(stick.x))
	if _flowing():
		player.velocity = player.velocity.move_toward(stick * flow_speed if stick != Vector2.ZERO else Vector2(0, -12), 1100.0 * delta)
		if randf() < 0.5:
			player.specks.add(player.global_position + Vector2(randf_range(-6, 6), randf_range(-20, -4)), -player.velocity * 0.15, Color(Elements.BRIGHT[Elements.WATER], 0.8), 0.5, 0.0, 2.0)
		if player.wants_to_jump():
			player._buffer = 0.0
			player.velocity.y = -flow_speed * 1.15
		return
	var deep := player.global_position.y - CHEST - pool.surface()
	# He floats up by himself, and bobs at the top.
	var wanted := Vector2(stick.x * swim_speed, stick.y * swim_speed * 0.85 if absf(stick.y) > 0.3 else -rise_speed)
	if deep < 3.0 and wanted.y < 0.0:
		wanted.y = 0.0
	player.velocity.x = move_toward(player.velocity.x, wanted.x, 420.0 * delta)
	player.velocity.y = move_toward(player.velocity.y, wanted.y, 420.0 * delta)
	if player.wants_to_jump() and _stroke_wait == 0.0:
		if deep < 9.0:
			pool.splash(player.global_position.x, 10)
			player._jump(signf(stick.x))
		else:
			player._buffer = 0.0
			player.velocity.y = -stroke
		_stroke_wait = 0.28


func _climb(delta: float) -> void:
	var stick: Vector2 = player._stick()
	player.global_position.x = move_toward(player.global_position.x, vine.global_position.x - player.facing * 3.0, 120.0 * delta)
	player.velocity = Vector2.ZERO
	if absf(stick.x) > 0.5:
		player.facing = int(signf(stick.x))
	if stick.y < -0.3 and player.global_position.y - 12.0 > vine.top() + 2.0:
		player.velocity.y = -climb_speed
	elif stick.y > 0.3:
		player.velocity.y = slide_speed
	_stride = fposmod(_stride - player.velocity.y * delta * 0.13, 8.0)


# --- The hook

func _mark_hook() -> void:
	var found := _find_hook() if player.power_ups.on(Elements.GROWTH) and mode != Mode.SWING else null
	if _nearest and is_instance_valid(_nearest) and _nearest != found:
		_nearest.near = false
	_nearest = found
	if found:
		found.near = true


## The closest hook above him, the way he is aiming if he is, and otherwise ahead of him.
func _find_hook() -> VineHook:
	var from: Vector2 = player.global_position + GRIP
	var stick: Vector2 = player._stick()
	var best: VineHook = null
	var least := hook_reach
	for found: VineHook in get_tree().get_nodes_in_group(&"hooks"):
		var away := found.global_position - from
		if away.length() > hook_reach or away.y > -8.0:
			continue
		if stick != Vector2.ZERO and absf(stick.angle_to(away)) > PI * 0.5:
			continue
		if player.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, found.global_position, 1, [player.get_rid()])):
			continue
		var far := away.length() + (30.0 if away.x * player.facing < -12.0 else 0.0)
		if far < least:
			least = far
			best = found
	return best


## X with the vine whip. Returns false if there is nothing to grab.
func grab() -> bool:
	if not player.power_ups.on(Elements.GROWTH) or mode == Mode.SWING:
		return false
	var found := _find_hook()
	if found == null:
		return false
	hook = found
	mode = Mode.SWING
	length = (player.global_position + GRIP).distance_to(hook.global_position)
	player.armed = true
	player._refresh_air_moves()
	player._somersault = 0.0
	player._flip = 1.0
	return true


func _swing(delta: float) -> void:
	var stick: Vector2 = player._stick()
	var at: Vector2 = player.global_position + GRIP
	var out := (at - hook.global_position).normalized()
	# The vine pulls in until he hangs clear, and then up and down shorten and lengthen it.
	if length > longest:
		length = move_toward(length, longest, 260.0 * delta)
	elif player.is_on_floor():
		length = move_toward(length, shortest, 160.0 * delta)
	elif absf(stick.y) > 0.5:
		length = clampf(length + signf(stick.y) * reel_speed * delta, shortest, longest)
	var speed: Vector2 = player.velocity + Vector2(0, swing_gravity * delta)
	var along := Vector2(out.y, -out.x)
	if along.x < 0.0:
		along = -along
	if absf(stick.x) > 0.3 and out.y > 0.1:
		speed += along * signf(stick.x) * pump * delta
	speed = speed.limit_length(top_speed)
	var next := at + speed * delta
	var away := next - hook.global_position
	if away.length() > length:
		next = hook.global_position + away.normalized() * length
		# Only what goes round the hook is kept.
		out = away.normalized()
		speed -= out * maxf(speed.dot(out), 0.0)
		player.velocity = (next - at) / delta
		player.velocity = player.velocity.limit_length(top_speed)
	else:
		player.velocity = speed
	if absf(player.velocity.x) > 40.0:
		player.facing = int(signf(player.velocity.x))


func _leave_swing() -> void:
	let_go()
	player.velocity *= 1.06
	if player.wants_to_jump():
		player.velocity.y = minf(player.velocity.y, 0.0) - leave_jump
		player._buffer = 0.0
	player._first_jump = false
	player._rising_jump = false
	player._air_animation = &"runjump"
	player._air_time = 0.0
	player._refresh_air_moves()


# --- His pose

## The animation (without its side) and frame to draw.
func pose() -> Array:
	match mode:
		Mode.CLIMB:
			return ["wallclimb", int(_stride)]
		Mode.SWING:
			var lean := (hook.global_position - player.global_position - GRIP)
			return ["vineswing", clampi(roundi(rad_to_deg(atan2(lean.x * player.facing, -lean.y)) / 15.0) + 4, 0, 8)]
	return []


## For swimming, the frame of the flying pose that points the way he is going. Zero is straight up.
func swim_frame() -> int:
	var going: Vector2 = player.velocity
	if going.length() < 30.0:
		return 0
	return clampi(roundi(absf(Vector2.UP.angle_to(going)) / (PI / 8.0)), 0, 8)
