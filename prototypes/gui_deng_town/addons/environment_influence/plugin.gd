@tool
extends EditorPlugin

func _enter_tree() -> void:
	var icon := EditorInterface.get_base_control().get_theme_icon("Node3D","EditorIcons")
	add_custom_type("EnvironmentInfluence","Node3D",preload("field.gd"),icon)
	add_custom_type("InfluencePatch","Node3D",preload("patch.gd"),icon)

func _exit_tree() -> void:
	remove_custom_type("InfluencePatch")
	remove_custom_type("EnvironmentInfluence")
