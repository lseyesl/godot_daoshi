extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	var scene = preload("res://scenes/previews/bridge_study.tscn").instantiate()
	root.add_child(scene)
	var grove = scene.grove
	var replaced := 0
	for old in scene.town.find_children("*","MeshInstance3D",true,false):
		if old.get_meta("master_kind",-1)==2 and old.global_position.distance_to(Vector3(1,0,-31))<1.:
			if old.visible: return fail("Original willow is still visible")
			replaced += 1
	if replaced!=1 or grove._trees.size()!=2: return fail("River tree count")
	for tree in grove._trees:
		var kind = tree.get_meta("master_kind")
		var levels = preload("res://scripts/bridge_study/trees/library.gd").levels(kind)
		if levels.size()!=4: return fail("Missing bake")
		var previous := 1000000
		for i in 4:
			grove.update_view(tree.global_position+Vector3.RIGHT*[4.,12.,22.,45.][i])
			if tree.mesh!=levels[i] or tree.get_meta("level")!=i: return fail("Incorrect LOD")
			var bounds:AABB = tree.global_transform*tree.mesh.get_aabb()
			if kind==2 and bounds.position.z< -33.75: return fail("Willow wind clearance")
			var count = tree.mesh.surface_get_array_len(0)
			if count>=previous or count==0: return fail("Unexpected vertex budget")
			previous = count
			for amount in [0.,.8]:
				grove.strength(amount)
				var wind = tree.get_surface_override_material(0).get_shader_parameter("wind_strength")
				if not is_equal_approx(wind,amount): return fail("Wind control")
			print(kind," LOD",i," ",count/3," triangles, ",tree.global_transform*tree.mesh.get_aabb())
	for i in 3:
		scene.set_time(i)
		if scene.town.clock.hour!=scene.HOURS[i]: return fail("Time mismatch")
	print("PASS bridge study")
	scene.queue_free()
	await process_frame
	quit()

func fail(reason:String):
	push_error(reason)
	quit(1)
