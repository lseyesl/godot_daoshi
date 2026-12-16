extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	for enabled in [true,false]:
		var town = preload("res://scenes/main.tscn").instantiate()
		town.painted_trees = enabled
		root.add_child(town)
		town.set_physics_process(false)
		var lod = town.tree_lod
		if enabled:
			assert(lod in town.director.wind_sources)
			lod.set_process(false)
			var landmarks = lod.entries.filter(func(e): return e.node is MultiMeshInstance3D)
			assert(landmarks.size()==1 and lod.entries.size()>1)
			var item = landmarks[0]
			var base = item.holder.get_instance_transform(0)
			lod.update_view(item.pos)
			while not item.levels[0]:
				await process_frame
				lod.update_view(item.pos)
			assert(item.holder.mesh.get_surface_count()==2)
			lod.update_view(item.pos + Vector3.ONE*100.)
			assert(item.holder.mesh==item.raw and item.holder.get_instance_transform(0)==base)
			print("PASS landmark and wind sources, managed ",lod.entries.size())
		else:
			assert(lod==null)
			print("PASS disabled")
		town.queue_free()
		await process_frame
	quit()
