@tool
extends EditorPlugin

func _enter_tree():
	add_custom_type("HorrorEvent","Node",preload("event.gd"),EditorInterface.get_base_control().get_theme_icon("AudioStreamPlayer3D","EditorIcons"))

func _exit_tree():
	remove_custom_type("HorrorEvent")
