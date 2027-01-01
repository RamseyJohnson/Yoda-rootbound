class_name CoreWarble
extends Sprite2D
## Warped air. `burst` makes a shockwave that removes itself. Otherwise it shimmers until it is freed.

const SHADER := preload("res://shaders/core_warble.gdshader")

var reach := 64.0
var wobble := 0.0
var _burst := false
var _life := 0.0
var _strength := 0.0
var _age := 0.0


static func shimmer(radius: float) -> CoreWarble:
	var warble := CoreWarble.new()
	warble._set_up(radius)
	return warble


## direction zero sends it out all round.
static func burst(radius: float, strength: float, direction := Vector2.ZERO, spread := 0.9, life := 0.34) -> CoreWarble:
	var warble := CoreWarble.new()
	warble._set_up(radius)
	warble._burst = true
	warble._life = life
	warble._strength = strength
	var paint: ShaderMaterial = warble.material
	paint.set_shader_parameter("aim", direction)
	paint.set_shader_parameter("spread", spread if direction != Vector2.ZERO else 4.0)
	return warble


func _set_up(radius: float) -> void:
	reach = radius
	var blank := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	blank.fill(Color.WHITE)
	texture = ImageTexture.create_from_image(blank)
	scale = Vector2(radius, radius)
	z_index = 40
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("reach", radius)


func _process(delta: float) -> void:
	_age += delta
	material.set_shader_parameter("age", _age)
	if not _burst:
		material.set_shader_parameter("wobble", wobble)
		return
	var t := _age / _life
	if t >= 1.0:
		queue_free()
		return
	material.set_shader_parameter("ring", lerpf(0.1, 0.92, 1.0 - (1.0 - t) * (1.0 - t)))
	material.set_shader_parameter("strength", _strength * (1.0 - t * 0.7))
	material.set_shader_parameter("wobble", _strength * 0.25 * (1.0 - t))
	material.set_shader_parameter("glow", 0.15 * (1.0 - t))
