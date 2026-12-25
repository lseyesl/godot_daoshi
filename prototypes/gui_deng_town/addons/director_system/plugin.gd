@tool
extends EditorPlugin

func _enter_tree():
	add_custom_type("DirectorStudio","Node",preload("studio.gd"),EditorInterface.get_base_control().get_theme_icon("Camera3D","EditorIcons"))

func _exit_tree():
	remove_custom_type("DirectorStudio")
