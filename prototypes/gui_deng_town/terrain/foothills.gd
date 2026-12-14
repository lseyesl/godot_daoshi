@tool
extends Terrain3D
## No painted textures: keep the slope shader visible when opening the scene.
func _ready() -> void:
	show_checkered = false
