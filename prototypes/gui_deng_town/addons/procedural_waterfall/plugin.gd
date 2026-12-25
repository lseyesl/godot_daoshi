@tool
extends EditorPlugin

func _enter_tree() -> void:
	var icon := EditorInterface.get_base_control().get_theme_icon("MeshInstance3D","EditorIcons")
	add_custom_type("ProceduralWaterfall","MeshInstance3D",preload("waterfall.gd"),icon)

func _exit_tree() -> void:
	remove_custom_type("ProceduralWaterfall")
