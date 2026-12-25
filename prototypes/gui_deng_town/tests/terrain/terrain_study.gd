extends SceneTree

func _initialize() -> void:
	call_deferred("check_study")

func check_study() -> void:
	var scene := preload("res://scenes/previews/terrain_study.tscn").instantiate()
	root.add_child(scene)
	for i in 4:
		await physics_frame
	var land := scene.get_node("Foothills") as Terrain3D
	if land.data.region_locations.size()!=4 or not land.material.shader_override_enabled or land.show_checkered:
		push_error("Missing regions or incorrect material")
		quit(1)
		return
	# Close pairs straddling a cell edge, including negative coordinates.
	var dressing = scene.get_node("Dressing")
	var cliffs := 0
	var samples := 0
	for batch in dressing.get_children():
		if not batch is MultiMeshInstance3D:
			continue
		var multi: MultiMesh = batch.multimesh
		var id = dressing.meshes.find_key(multi.mesh)
		if id < dressing.CLIFF_START:
			continue
		cliffs += multi.instance_count
		if dressing.feet[id].size() < 7:
			push_error("Missing cliff bottom ring")
			quit(1)
			return
		# The headless dummy renderer doesn't retain MultiMesh transforms.
		if DisplayServer.get_name() == "headless":
			continue
		for i in multi.instance_count:
			var tr := multi.get_instance_transform(i)
			for v: Vector3 in dressing.feet[id]:
				var base := tr*v
				var ground := land.data.get_height(base)
				if not is_finite(ground) or ground < base.y+.44:
					push_error("Exposed rock base at %s" % base)
					quit(1)
					return
				samples += 1
	if cliffs == 0:
		push_error("Missing cliff instances")
		quit(1)
		return
	print("PASS cliff instances: ",cliffs," buried base samples: ",samples)
	var stems := {}
	if not dressing.reserve_root(stems,Vector3(-.1,0,-.1)) \
			or dressing.reserve_root(stems,Vector3(.1,2,.1)) \
			or not dressing.reserve_root(stems,Vector3(4,0,0)):
		push_error("Incorrect pine spacing across cells")
		quit(1)
		return
	var hits := 0
	var retries := 0
	var exclude: Array[RID] = [scene.get_node("Dressing/TrailRocks").get_rid()]
	var space := land.get_world_3d().direct_space_state
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = SphereShape3D.new()
	probe.shape.radius = .045
	probe.exclude = exclude
	for x in range(-96,201,9):
		for z in range(-100,155,13):
			var p := Vector3(x,0,z)
			var h := land.data.get_height(p)
			var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*125,p-Vector3.UP*8)
			ray.exclude = exclude
			var intersection := space.intersect_ray(ray)
			if intersection.is_empty():
				# A zero-area vertical ray can miss a shared triangle vertex. Verify
				# the original vertex with a solid probe before testing an adjacent face.
				probe.transform = Transform3D(Basis.IDENTITY,Vector3(x,h,z))
				if space.intersect_shape(probe,1).is_empty():
					push_error("No solid ground at %s" % p)
					quit(1)
					return
				retries += 1
				var offset := Vector3(.003,0,.002)
				ray.from += offset
				ray.to += offset
				intersection = space.intersect_ray(ray)
			if not is_finite(h) or intersection.is_empty() or absf(intersection.position.y-h)>.08:
				push_error("Terrain collision mismatch at %s" % p)
				quit(1)
				return
			hits += 1
	print("PASS terrain regions, material, height and collision samples: ",hits, " vertex retries: ", retries)
	scene.queue_free()
	await process_frame
	quit()
