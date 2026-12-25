@tool
extends EditorPlugin

func _enter_tree():
	add_custom_type("LocalFogBank","Node3D",preload("bank.gd"),EditorInterface.get_base_control().get_theme_icon("FogVolume","EditorIcons"))

func _exit_tree():
	remove_custom_type("LocalFogBank")
