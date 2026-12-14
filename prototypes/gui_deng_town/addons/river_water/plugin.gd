@tool
extends EditorPlugin

func _enter_tree() -> void:
	add_custom_type("RiverWater", "Path3D", preload("river.gd"), get_editor_interface().get_base_control().get_theme_icon("Path3D", "EditorIcons"))

func _exit_tree() -> void:
	remove_custom_type("RiverWater")
