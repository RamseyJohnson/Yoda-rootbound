class_name CoreWarble
extends Sprite2D
## Faintly warped air around something the core is moving. It follows its parent.
## Call `show_for` every physics frame, and it fades in and out by itself.

const SHADER := preload("res://shaders/core_warble.gdshader")
## Most pixels the air shifts by. Lower is subtler.
const STRENGTH := 0.8

var _wobble := 0.0
var _age := 0.0


## `size` is how wide the thing is.
static func around(body: Node2D, size: float) -> CoreWarble:
	var warble := CoreWarble.new()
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
	body.add_child(warble)
	return warble


func show_for(moving: bool, delta: float) -> void:
	_wobble = move_toward(_wobble, STRENGTH if moving else 0.0, delta * (6.0 if moving else 2.5))


func _process(delta: float) -> void:
	_age += delta
	visible = _wobble > 0.05
	global_position = get_parent().global_position.round()
	material.set_shader_parameter("age", _age)
	material.set_shader_parameter("wobble", _wobble)
