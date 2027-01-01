extends Node
## What he does against walls: push, cling, run up them, pull himself over the top, and jump off them.
##
## On the floor, holding towards a wall pushes it. In the air:
## - holding straight at it clings, and he slides down slowly
## - holding down and towards it slides faster
## - holding up and towards it runs up it for a short time, then clings. He can't start while falling
## - reaching the top of it, he pulls himself up
## - jump kicks him away from it, with no control for a moment
##
## He cannot climb one wall by jumping off it again and again. Each wall gives one real jump,
## until he lands or jumps off a different wall. After that, jump only drops him off it.

enum Mode { NONE, PUSH, CLING, RUN, LEDGE }

@export_group("Cling")
@export var slide_speed := 30.0
@export var fast_slide_speed := 130.0
## How quickly a fall is slowed to the slide speed.
@export var grip := 1000.0

@export_group("Wall run")
## Measured in time, not distance, so core speed takes him further.
@export var run_time := 1.0
@export var run_speed := 125.0
## He can only start running up a wall if he is falling slower than this. Any faster and he clings.
@export var run_max_fall := 40.0
## On: he scrambles up with his hands on the wall. Off: he runs up it, pumping his arms.
@export var hands_on_wall := true

@export_group("Ledge")
## How long he hangs before pulling himself up.
@export var ledge_hang := 0.05
@export var ledge_climb_speed := 150.0
@export var ledge_step_speed := 120.0

@export_group("Wall jump")
@export var jump_push := 195.0
@export var jump_height := 36.0
## How long he is carried away from the wall before he can steer.
@export var forced_time := 0.18
## Jump still works for this long after he lets go of the wall.
@export var late_jump := 0.1
## Sideways speed when he drops off a wall he has already used.
@export var drop_push := 110.0

const REACH := 2.0
## Heights above his feet that must be against the wall, so he ignores low steps and ledges.
const HAND_HEIGHT := 21.0
const FOOT_HEIGHT := 5.0
## The top of a wall can be grabbed when it is this far above his feet.
const LEDGE_LOW := 3.0
const LEDGE_HIGH := 29.0
## Where he ends up standing, measured in from the corner.
const LEDGE_IN := 6.0

var mode := Mode.NONE
## Which way the wall is: -1 left, 1 right.
var side := 0
var run_left := 0.0
var fast := false
## The corner he is pulling himself over.
var corner := Vector2.ZERO

var _forced := 0.0
var _late := 0.0
var _hang := 0.0
## Walls are told apart by which way they face and where their surface is.
var _wall := Vector2i.ZERO
var _used := Vector2i.ZERO
var _run_wall := Vector2i.ZERO

@onready var player: CharacterBody2D = get_parent()


func on_wall() -> bool:
	return mode == Mode.CLING or mode == Mode.RUN


## True while a wall jump carries him and the stick is ignored.
func forced() -> bool:
	return _forced > 0.0


func can_jump() -> bool:
	return on_wall() or _late > 0.0


func run_speed_now() -> float:
	return run_speed * player.core_speed.multiplier()


## Called by the player every physics frame, before he moves. `free` is false while something else has hold of him.
func tick(on_floor: bool, free: bool, delta: float) -> void:
	_forced = maxf(_forced - delta, 0.0)
	_late = maxf(_late - delta, 0.0)
	if on_floor:
		_forced = 0.0
		_late = 0.0
		_used = Vector2i.ZERO
		_run_wall = Vector2i.ZERO
		run_left = run_time
	if mode == Mode.LEDGE:
		return
	var before := mode
	mode = Mode.NONE
	if not free or forced():
		return
	var stick: Vector2 = player._stick()
	if stick == Vector2.ZERO:
		return
	var aim := Vector2.from_angle(snappedf(stick.angle(), PI / 4.0))
	var towards := roundi(aim.x)
	var up := aim.y < -0.3
	if towards == 0:
		return
	if not on_floor and aim.y < 0.3 and (before == Mode.RUN or before == Mode.CLING or player.velocity.y > -60.0) and _find_ledge(towards):
		return
	if not player.test_move(player.global_transform, Vector2(towards * REACH, 0.0)):
		return
	# Where the wall's surface is at each height, or INF if there is none.
	var hands := _surface(towards, HAND_HEIGHT)
	var feet := _surface(towards, FOOT_HEIGHT)
	if on_floor:
		if hands < INF and feet < INF:
			mode = Mode.PUSH
			side = towards
		return
	if hands == INF or feet == INF:
		return
	side = towards
	_wall = Vector2i(side, roundi(hands))
	if _wall != _run_wall:
		# A different wall, so he can run again.
		_run_wall = _wall
		run_left = run_time
	if player.is_on_ceiling():
		run_left = 0.0
	var rising: bool = before == Mode.RUN or (before != Mode.CLING and player.velocity.y < run_max_fall)
	if up and run_left > 0.0 and rising:
		mode = Mode.RUN
	elif player.velocity.y >= 0.0 or before == Mode.RUN or before == Mode.CLING:
		mode = Mode.CLING
	if on_wall():
		fast = aim.y > 0.3
		_late = late_jump
		player.facing = side


## Moves him while he is on the wall, in place of running and falling.
func move(delta: float) -> void:
	player.velocity.x = side * 30.0
	if mode == Mode.RUN:
		run_left = maxf(run_left - delta, 0.0)
		# Coming in faster than he can run, he keeps that speed as it fades.
		player.velocity.y = minf(player.velocity.y + player._gravity() * delta, -run_speed_now())
	else:
		player.velocity.y = move_toward(player.velocity.y, fast_slide_speed if fast else slide_speed, grip * delta)


## Kicks away from the wall. The first jump off each wall is a real one and gives back his air moves.
## Returns false if this wall was already used, when he only drops off it.
func jump() -> bool:
	var away := -side
	var fresh := _wall != _used
	mode = Mode.NONE
	_late = 0.0
	_forced = forced_time if fresh else forced_time * 0.7
	player.facing = away
	if fresh:
		_used = _wall
		player.velocity = Vector2(away * jump_push, -sqrt(2.0 * player._gravity() * jump_height))
	else:
		player.velocity = Vector2(away * drop_push, maxf(player.velocity.y, 0.0))
	return fresh


func _surface(towards: int, height: float) -> float:
	var from := player.global_position + Vector2(0.0, -height)
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(towards * (5.0 + REACH + 1.0), 0.0), 1, [player.get_rid()])
	var hit := player.get_world_2d().direct_space_state.intersect_ray(ray)
	return hit.position.x if not hit.is_empty() and absf(hit.normal.x) > 0.9 else INF


## Looks for the top of a wall within reach, with room to stand on it, and takes hold of it.
func _find_ledge(towards: int) -> bool:
	var feet: Vector2 = player.global_position
	var space := player.get_world_2d().direct_space_state
	# The wall itself, near his feet or near his chest.
	var face := INF
	for height: float in [1.0, 8.0, 15.0, 22.0]:
		face = _surface(towards, height)
		if face < INF:
			break
	if face == INF:
		return false
	var above := Vector2(face + towards * 2.0, feet.y - LEDGE_HIGH)
	var point := PhysicsPointQueryParameters2D.new()
	point.position = above
	point.collision_mask = 1
	if not space.intersect_point(point, 1).is_empty():
		return false
	var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(above, Vector2(above.x, feet.y - LEDGE_LOW), 1, [player.get_rid()]))
	if hit.is_empty() or hit.normal.y > -0.9:
		return false
	var top := Vector2(face, hit.position.y)
	# Room for him on top, and in the way up.
	var box := RectangleShape2D.new()
	box.size = Vector2(9.0, 25.0)
	var room := PhysicsShapeQueryParameters2D.new()
	room.shape = box
	room.exclude = [player.get_rid()]
	room.collision_mask = 1
	for spot: Vector2 in [top + Vector2(towards * LEDGE_IN, -13.5), Vector2(feet.x, top.y - 13.5)]:
		room.transform = Transform2D(0.0, spot)
		if not space.intersect_shape(room, 1).is_empty():
			return false
	corner = top
	side = towards
	mode = Mode.LEDGE
	_hang = ledge_hang
	_late = 0.0
	player.facing = side
	player.velocity = Vector2.ZERO
	return true


## Moves him up and over the corner. He is carried, so nothing else moves him meanwhile.
func climb(delta: float) -> void:
	_hang -= delta
	if _hang > 0.0:
		return
	var at: Vector2 = player.global_position
	at.y = move_toward(at.y, corner.y, ledge_climb_speed * delta)
	if at.y - corner.y < 7.0:
		at.x = move_toward(at.x, corner.x + side * LEDGE_IN, ledge_step_speed * delta)
	player.global_position = at
	if at.is_equal_approx(Vector2(corner.x + side * LEDGE_IN, corner.y)):
		mode = Mode.NONE
		player.velocity = Vector2(signf(Input.get_axis(&"move_left", &"move_right")) * player.run_speed * 0.5, 10.0)


## Which drawing of the climb fits how far up he is.
func climb_frame() -> int:
	var height: float = player.global_position.y - corner.y
	if height < 2.0 and (player.global_position.x - corner.x) * side > 0.0:
		return 4
	return 0 if height > 23.0 else 1 if height > 15.0 else 2 if height > 7.0 else 3


## Where his feet belong in each of those drawings, so his hands stay on the corner.
func climb_spot(frame: int) -> Vector2:
	return corner + Vector2(side * LEDGE_IN, 0.0) if frame == 4 else corner + Vector2(-side * 5.0, [27.0, 19.0, 11.0, 4.0][frame])


## Called when something knocks him off or moves him elsewhere.
func let_go() -> void:
	mode = Mode.NONE
