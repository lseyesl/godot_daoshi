@tool
extends EditorPlugin

func _enter_tree():
	var icon := EditorInterface.get_base_control().get_theme_icon("Skeleton3D","EditorIcons")
	add_custom_type("CharacterVisual","Node3D",preload("visual.gd"),icon)

func _exit_tree():
	remove_custom_type("CharacterVisual")
