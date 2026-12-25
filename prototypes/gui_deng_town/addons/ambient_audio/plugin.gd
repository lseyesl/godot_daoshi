@tool
extends EditorPlugin

func _enter_tree() -> void:
	var icon := EditorInterface.get_base_control().get_theme_icon("AudioStreamPlayer3D","EditorIcons")
	add_custom_type("AmbientMixer","Node3D",preload("mixer.gd"),icon)
	add_custom_type("AmbientZone","Node3D",preload("zone.gd"),icon)

func _exit_tree() -> void:
	remove_custom_type("AmbientZone")
	remove_custom_type("AmbientMixer")
