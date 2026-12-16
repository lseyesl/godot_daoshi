extends SceneTree

var count := 0
var failed := false

func _initialize() -> void:
	check_folder("res://scenes")
	print("Checked %d packed scenes" % count)
	quit(1 if failed or count == 0 else 0)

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
