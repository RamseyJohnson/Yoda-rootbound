@tool
extends ColorRect
## Darkness. His fire, and anything else alight, pushes it back. Anything in the "lights" group with a lights() method counts.


func _ready() -> void:
	z_index = 20
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	material.shader = preload("res://shaders/dark.gdshader")


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var spots := PackedVector3Array()
	for source in get_tree().get_nodes_in_group(&"lights"):
		for light: Array in source.lights():
			if spots.size() < 16:
				spots.append(Vector3(light[0].x, light[0].y, light[1]))
	material.set_shader_parameter("count", spots.size())
	while spots.size() < 16:
		spots.append(Vector3(0, 0, 1))
	material.set_shader_parameter("spots", spots)
