@tool
extends EditorPlugin

func _enter_tree() -> void:
	var icons := get_editor_interface().get_base_control()
	add_custom_type("ProceduralTree", "MeshInstance3D", preload("tree.gd"), icons.get_theme_icon("MeshInstance3D", "EditorIcons"))
	add_custom_type("ProceduralForest", "Node3D", preload("forest.gd"), icons.get_theme_icon("MultiMeshInstance3D", "EditorIcons"))
	add_custom_type("TreeLine", "Path3D", preload("tree_line.gd"), icons.get_theme_icon("Path3D", "EditorIcons"))

func _exit_tree() -> void:
	for type in ["TreeLine", "ProceduralForest", "ProceduralTree"]:
		remove_custom_type(type)
