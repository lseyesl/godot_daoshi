@tool
extends EditorPlugin

func _enter_tree() -> void:
	add_custom_type("ProceduralRock","MeshInstance3D",preload("rock.gd"),EditorInterface.get_base_control().get_theme_icon("MeshInstance3D","EditorIcons"))

func _exit_tree() -> void:
	remove_custom_type("ProceduralRock")
