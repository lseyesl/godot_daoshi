extends SceneTree

func _initialize() -> void:
	var directory := OS.get_cmdline_user_args()[0]
	var count := 0
	for file in DirAccess.get_files_at(directory):
		if file.get_extension() != "glb":
			continue
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		assert(doc.append_from_file(directory.path_join(file), state) == OK)
		var model := doc.generate_scene(state)
		var rigs := model.find_children("*", "Skeleton3D")
		assert(rigs.size() == 1)
		var skeleton: Skeleton3D = rigs[0]
		for key in ["head", "left_hand", "right_hand", "left_knee", "right_knee"]:
			assert(skeleton.find_bone(key) >= 0)
		var surfaces := 0
		var vertices := 0
		for item in model.find_children("*", "MeshInstance3D"):
			assert(item.skin != null and item.get_aabb().size.is_finite())
			for i in item.mesh.get_surface_count():
				surfaces += 1
				vertices += item.mesh.surface_get_array_len(i)
		print(file, " bones=", skeleton.get_bone_count(), " surfaces=", surfaces, " vertices=", vertices)
		model.free()
		count += 1
	assert(count == 11)
	print("Validated ", count, " GNM models")
	quit()
