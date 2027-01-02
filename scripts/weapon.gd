extends Node2D
## Draws the weapon in his right hand, and its smears, on two layers: one in front of him
## and one behind, so a swing can wrap right round his body.
## Each weapon has its own folder in assets/weapons with the same sheets, named
## <pose>_<near or far>_<front or back>. near is for facing right, far for facing left.

const FRAME_WIDTH := 96
const SETS: Array[StringName] = [&"idle", &"run", &"dash", &"skid", &"wallpush", &"cling", &"wallclimb", &"walljump", &"ledge", &"droproll", &"jump", &"runjump", &"fall", &"airtwist", &"somersault", &"corejump", &"corepush", &"corefly", &"corecharge", &"corelift", &"corethrow", &"corepull", &"coreslam", &"coretap", &"coreabsorb", &"coreabsorbair", &"coreburst", &"smashcharge", &"imbue", &"imbueair", &"stow", &"vineswing", &"crouch", &"hurt", &"death", &"heal"]

## "stick" is the plain one he starts with. "gimer" is the upgrade that lets him heal.
@export var weapon := "stick":
	set(value):
		weapon = value
		if is_node_ready():
			_load()

const IMBUE := preload("res://shaders/imbue.gdshader")
## It gutters for this long before it goes out.
const GUTTER := 1.4

var _sheets := {}
var _flames: ShaderMaterial
var _age := 0.0
var _kind := &""
var _ember_timer := 0.0
## Where the weapon is in each frame of each sheet, for embers.
var _spots := {}

@onready var behind: Sprite2D = $Behind
@onready var in_front: Sprite2D = $"../WeaponInFront"


func _ready() -> void:
	_load()


func _load() -> void:
	_sheets.clear()
	_spots.clear()
	for animation: StringName in SETS + $"../Melee".ATTACKS.keys():
		for side: String in ["near", "far"]:
			for part: String in ["front", "back"]:
				var key := "%s_%s_%s" % [animation, side, part]
				_sheets[key] = load("res://assets/weapons/%s/%s.png" % [weapon, key])


## Matches the weapon to what the body sprite is showing.
func follow(body: AnimatedSprite2D, drawn: bool, tint: Color) -> void:
	var side := "far" if body.flip_h else "near"
	var key := String(body.animation)
	if not key.ends_with("_near") and not key.ends_with("_far"):
		key = "%s_%s" % [key, side]
	_draw_layer(in_front, key + "_front", body, drawn, tint)
	_draw_layer(behind, key + "_back", body, drawn, tint)


func _draw_layer(layer: Sprite2D, key: String, body: AnimatedSprite2D, drawn: bool, tint: Color) -> void:
	layer.visible = drawn and _sheets.has(key)
	if not layer.visible:
		return
	var sheet: Texture2D = _sheets[key]
	layer.texture = sheet
	layer.hframes = sheet.get_width() / FRAME_WIDTH
	layer.frame = body.frame
	layer.flip_h = body.flip_h
	layer.modulate = tint
	layer.position = body.position
	# Plasma makes his swings longer.
	var melee: Node = get_parent().melee
	var longer: float = melee.PLASMA_REACH if _kind == Elements.PLASMA and melee.active and melee.attack not in melee.KICKS else 1.0
	layer.scale = Vector2(longer, longer)
	layer.position += Vector2(0, -14) * (1.0 - longer)


func heals() -> bool:
	return weapon == "gimer"


## Shows the energy in it, called every physics frame. `left` is how many seconds it has to go.
func burn(kind: StringName, left: float, delta: float) -> void:
	_kind = kind
	if kind == &"":
		in_front.material = null
		behind.material = null
		return
	if _flames == null:
		_flames = ShaderMaterial.new()
		_flames.shader = IMBUE
	_age += delta
	in_front.material = _flames
	behind.material = _flames
	_flames.set_shader_parameter("style", [Elements.FIRE, Elements.ELECTRIC, Elements.PLASMA, Elements.GROWTH].find(kind))
	_flames.set_shader_parameter("colour", Elements.COLOURS[kind])
	_flames.set_shader_parameter("bright", Elements.BRIGHT[kind])
	_flames.set_shader_parameter("age", _age)
	_flames.set_shader_parameter("strength", 1.0 if left > GUTTER else 0.25 + 0.6 * absf(sin(left * 13.0)))
	_ember_timer -= delta
	if _ember_timer <= 0.0:
		_ember_timer = 0.035
		for layer: Sprite2D in [in_front, behind]:
			if not layer.visible:
				continue
			var spots := _spots_in(layer)
			if spots.is_empty():
				continue
			var spot: Vector2 = spots[randi() % spots.size()]
			if layer.flip_h:
				spot.x = FRAME_WIDTH - 1 - spot.x
			var drift := Vector2(randf_range(-12, 12), randf_range(-40, -12)) if kind == Elements.FIRE else Vector2.from_angle(randf() * TAU) * randf_range(10, 45)
			get_parent().specks.add(layer.global_position + layer.offset + spot, drift, Color(Elements.COLOURS[kind], 0.9), 0.45, 0.0, 2.0 if randf() < 0.4 else 1.0)


func _spots_in(layer: Sprite2D) -> PackedVector2Array:
	var key := [layer.texture, layer.frame]
	if _spots.has(key):
		return _spots[key]
	var found := PackedVector2Array()
	var picture := layer.texture.get_image()
	if picture and not picture.is_empty():
		if picture.is_compressed():
			picture.decompress()
		for y in range(0, picture.get_height(), 2):
			for x in range(0, FRAME_WIDTH, 2):
				if picture.get_pixel(layer.frame * FRAME_WIDTH + x, y).a > 0.5:
					found.append(Vector2(x, y))
	_spots[key] = found
	return found
