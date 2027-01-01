extends Node2D
## Draws the weapon in his right hand, on its own layer.
## Facing right that is his near hand, so it goes in front of him. Facing left it is his
## far hand, so it goes behind him. Each weapon has its own folder in assets/weapons,
## with the same sheets, so changing weapon does not touch his body sprites.

const FRAME_WIDTH := 96
const SETS: Array[StringName] = [&"idle", &"run", &"jump", &"runjump", &"fall", &"airtwist", &"crouch"]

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
			_sheets["%s_%s" % [animation, side]] = load("res://assets/weapons/%s/%s_%s.png" % [weapon, animation, side])


## Matches the weapon to what the body sprite is showing.
func follow(body: AnimatedSprite2D, drawn: bool, tint: Color) -> void:
	var side := "far" if body.flip_h else "near"
	var key := String(body.animation)
	if not key.ends_with("_near") and not key.ends_with("_far"):
		key = "%s_%s" % [key, side]
	var layer := behind if body.flip_h else in_front
	behind.visible = false
	in_front.visible = false
	if not drawn or not _sheets.has(key):
		return
	var sheet: Texture2D = _sheets[key]
	layer.texture = sheet
	layer.hframes = sheet.get_width() / FRAME_WIDTH
	layer.frame = body.frame
	layer.flip_h = body.flip_h
	layer.modulate = tint
	layer.position = body.position
	layer.visible = true
