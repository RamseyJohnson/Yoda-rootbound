class_name CoreWarble
extends Sprite2D
## Faintly warped air around something the core is moving. It follows that thing.
## Call `show_for` every physics frame, and it fades in and out by itself.

const SHADER := preload("res://shaders/core_warble.gdshader")
## Most pixels the air shifts by. Lower is subtler.
const STRENGTH := 0.8

## How far it bends the air, in pixels, and how hard it draws it in to the middle.
var strength := STRENGTH
var pull := 0.0
## Its middle, measured from its parent.
var at := Vector2.ZERO
var _wobble := 0.0
var _age := 0.0
var _body: Node2D


## `size` is how wide the thing is. `holder` is the node to keep it in, if not the thing itself.
static func around(body: Node2D, size: float, holder: Node = null) -> CoreWarble:
	var warble := CoreWarble.new()
	warble._body = body
	var reach := size * 0.6 + 9.0
	var blank := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	blank.fill(Color.WHITE)
	warble.texture = ImageTexture.create_from_image(blank)
	warble.scale = Vector2(reach, reach)
	# It does not turn when the thing tumbles.
	warble.top_level = true
	warble.z_index = 40
	warble.visible = false
	warble.material = ShaderMaterial.new()
	warble.material.shader = SHADER
	warble.material.set_shader_parameter("reach", reach)
	warble.material.set_shader_parameter("still", size * 0.55 / reach)
	(holder if holder else body).add_child(warble)
	return warble


## Share of its radius that does not bend. 0 bends the middle too.
func keep_still(share: float) -> void:
	material.set_shader_parameter("still", share)


## Cuts it off sharply outside a cone that points one way from its middle.
func only_way(way: Vector2, half_angle: float) -> void:
	material.set_shader_parameter("only_way", way)
	material.set_shader_parameter("cone", cos(half_angle))


func show_for(moving: bool, delta: float) -> void:
	_wobble = move_toward(_wobble, 1.0 if moving else 0.0, delta * (6.0 if moving else 2.5))


func _process(delta: float) -> void:
	_age += delta
	visible = _wobble > 0.05
	global_position = (_body.global_position + at).round()
	material.set_shader_parameter("age", _age)
	material.set_shader_parameter("wobble", _wobble * strength)
	material.set_shader_parameter("pull", _wobble * pull)
