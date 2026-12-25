@tool
extends Terrain3D
## Bind at runtime and in the editor without overwriting painted terrain data.
func _ready() -> void:
	show_checkered = false
	var maps=preload("soil/maps.gd").MAPS
	for key in maps:material.set_shader_param(key,maps[key])
