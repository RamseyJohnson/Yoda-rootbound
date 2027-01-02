extends Node2D
## Draws the weapon in his right hand, and its smears, on two layers: one in front of him
## and one behind, so a swing can wrap right round his body.
## Each weapon has its own folder in assets/weapons with the same sheets, named
## <pose>_<near or far>_<front or back>. near is for facing right, far for facing left.

const FRAME_WIDTH := 96
const SETS: Array[StringName] = [&"idle", &"run", &"dash", &"skid", &"wallpush", &"cling", &"wallclimb", &"walljump", &"ledge", &"droproll", &"jump", &"runjump", &"fall", &"airtwist", &"somersault", &"corejump", &"corepush", &"corefly", &"corecharge", &"corelift", &"corethrow", &"corepull", &"coreslam", &"coretap", &"coreabsorb", &"coreabsorbair", &"coreburst", &"smashcharge", &"stow", &"crouch", &"hurt", &"death", &"heal"]

@export var weapon := "stick":
	set(value):
		weapon = value
		if is_node_ready():
			_load()

var _sheets := {}

@onready var behind: Sprite2D = $Behind
@onready var in_front: Sprite2D = $"../WeaponInFront"


func _ready() -> void:
	_load()


func _load() -> void:
	_sheets.clear()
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
