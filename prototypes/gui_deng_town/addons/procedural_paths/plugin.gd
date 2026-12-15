@tool
extends EditorPlugin

func _enter_tree() -> void:
	var icon := EditorInterface.get_base_control().get_theme_icon("Path3D", "EditorIcons")
	add_custom_type("ProceduralPath", "Path3D", preload("path.gd"), icon)

func _exit_tree() -> void:
	remove_custom_type("ProceduralPath")
