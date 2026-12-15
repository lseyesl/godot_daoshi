@tool
extends EditorPlugin

func _enter_tree():
	add_custom_type("StoryAnchor3D","Marker3D",preload("anchor.gd"),get_editor_interface().get_base_control().get_theme_icon("Marker3D","EditorIcons"))

func _exit_tree():
	remove_custom_type("StoryAnchor3D")
