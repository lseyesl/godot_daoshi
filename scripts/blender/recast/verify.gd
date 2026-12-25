extends SceneTree
# Standalone GLB smoke test. Run outside the production project.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var clips := 0
	var args := OS.get_cmdline_user_args()
	var directory := args[0]
	var count := 0
	for file in DirAccess.get_files_at(directory):
		if file.get_extension() != "glb":
			continue
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		assert(doc.append_from_file(directory.path_join(file), state) == OK)
		var model := doc.generate_scene(state)
		assert(model != null)
		var rigs := model.find_children("*", "Skeleton3D")
		assert(rigs.size() == 1)
		var faces := 0
		var parts := 0
		for item in model.find_children("*", "MeshInstance3D"):
			faces += item.get_blend_shape_count()
			if item.name in [&"GNM Body", &"Sleeves", &"GNM_Body"]:
				assert(item.skin != null)
				parts += 1
		print(file, " bones=", rigs[0].get_bone_count(), " expression channels=", faces, " new parts=", parts)
		root.add_child(model)
		for player in model.find_children("*", "AnimationPlayer"):
			for clip in player.get_animation_list():
				var anim = player.get_animation(clip)
				assert(anim.length > 0.0)
				player.play(clip)
				var samples := []
				for t in [0.15, 0.48, 0.79]:
					player.seek(t * anim.length, true)
					var values := []
					for i in rigs[0].get_bone_count():
						var pose = rigs[0].get_bone_pose(i)
						assert(pose.is_finite())
						values.append(pose)
					samples.append(values)
				assert(samples[0] != samples[1] or samples[1] != samples[2], clip)
				clips += 1
		model.free()
		assert(parts == 2 and faces == (0 if file == "shen-zhao.glb" else 24))
		count += 1
	print("Validated ", count, " models and ", clips, " clips")
	if count == 11:
		assert(clips == 46)
	quit(0 if count == int(args[1]) else 1)
