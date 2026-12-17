@tool
extends EditorPlugin

func _enter_tree():
	add_custom_type("WildlifeHabitat","Node3D",preload("habitat.gd"),EditorInterface.get_base_control().get_theme_icon("Path3D","EditorIcons"))

func _exit_tree():
	remove_custom_type("WildlifeHabitat")
