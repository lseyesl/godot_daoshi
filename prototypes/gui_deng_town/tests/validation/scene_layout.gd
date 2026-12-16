extends SceneTree

const Modules = preload("res://scenes/parts/modules.gd")
const ENTRIES := ["main.tscn", "one_night.tscn", "red_thread.tscn"]

var count := 0
var failed := false

func _initialize() -> void:
	for file in ENTRIES:
		require_scene("res://scenes/" + file)
	for folder in ["res://scenes", "res://scenes/parts"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".tscn") and (folder != "res://scenes" or file not in ENTRIES):
				push_error("Unclassified scene: " + folder.path_join(file))
				failed = true
	for key in Modules.FOLDERS:
		require_scene(Modules.path(key))
	check_folder("res://scenes")
	print("Checked %d packed scenes" % count)
	quit(1 if failed or count == 0 else 0)

func require_scene(path: String) -> void:
	if not FileAccess.file_exists(path):
		push_error("Missing scene: " + path)
		failed = true

func check_folder(folder: String) -> void:
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".tscn"):
			continue
		var path := folder.path_join(file)
		var packed := load(path) as PackedScene
		if not packed or not packed.can_instantiate():
			push_error(path)
			failed = true
			continue
		count += 1
	for child in DirAccess.get_directories_at(folder):
		check_folder(folder.path_join(child))
