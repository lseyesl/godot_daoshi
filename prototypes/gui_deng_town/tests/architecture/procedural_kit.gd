extends SceneTree

const EXAMPLE = preload("res://examples/architecture/procedural_courtyard.tscn")
var failed := false

func _initialize():
	call_deferred("run")

func check(condition: bool, message: String):
	if not condition:
		push_error(message)
		failed = true

func run():
	var scene = EXAMPLE.instantiate()
	root.add_child(scene)
	for i in 4:
		await physics_frame
	var house = scene.get_node("House")
	var roof = house.get_node("Roof")
	var path = scene.get_node("Lane")
	var scatter = scene.get_node("Scatter")
	if not OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	var space = scene.get_world_3d().direct_space_state
	var door = PhysicsRayQueryParameters3D.create(Vector3(0,1,4),Vector3(0,1,2))
	check(space.intersect_ray(door).is_empty(), "Entrance blocked")
	var window = PhysicsRayQueryParameters3D.create(Vector3(3,1,4),Vector3(3,1,2))
	check(not space.intersect_ray(window).is_empty(), "Window missing collision")
	var stair = PhysicsRayQueryParameters3D.create(Vector3(1,2,6),Vector3(1,-2,6))
	check(not space.intersect_ray(stair).is_empty(), "Stair surface missing collision")
	var parts = house._output.get_child_count()
	check(parts > 15, "Missing bays")
	house.floors = 2
	await process_frame
	check(house._output.get_child_count() > parts*2, "Floor setter")
	check(house.get_child_count() == 2 and roof.get_parent() == house, "Manual children removed")
	var caps = roof._output.get_child(2).multimesh.instance_count
	roof.damage = 0.55
	await process_frame
	check(roof._output.get_child(2).multimesh.instance_count < caps, "Broken tiles")
	var view = path._output.get_child(0)
	check(view.get_child_count() == 1, "Missing path collision")
	var size = view.mesh.get_aabb().size
	path.curve.set_point_position(2,Vector3(1,-1,18))
	await process_frame
	check(path._output.get_child(0).mesh.get_aabb().size.z > size.z+4, "Curve edits ignored")
	var points := []
	for transforms in scatter.placements().values():
		for tr in transforms:
			var p = Vector2(tr.origin.x,tr.origin.z)
			for rect in scatter.exclude:
				check(not rect.has_point(p), "In exclusion")
			for other in points:
				check(p.distance_to(other) >= scatter.spacing-0.0001, "Spacing violated")
			points.append(p)
	check(points.size() == scatter.count, "Density")
	scatter.rebuild()
	var first = scatter.placements().values()[0][0].origin
	check(Vector2(first.x,first.z) == points[0], "Seed drift")
	var packed := PackedScene.new()
	check(packed.pack(scene) == OK, "Pack failed")
	var restored = packed.instantiate()
	root.add_child(restored)
	await process_frame
	for node in ["House","House/Roof","Lane","Scatter"]:
		var obj = restored.get_node(node)
		check(obj.get_child_count(true) == obj.get_child_count()+1 and obj._output.get_child_count()>0, "Reload "+node)
	var probe = restored.get_node("Scatter")
	probe.area = Vector2(0.5,0.5)
	probe.position = Vector3(1,1,6)
	probe.exclude.clear()
	probe.count = 1
	probe.project_to_ground = true
	var projected = probe.placements().values().reduce(func(a,b):return a+b,[])
	check(projected.size() == 1 and projected[0].origin.y < -1.0, "Projection onto stairs")
	probe.ground_mask = 0
	check(probe.placements().values().reduce(func(a,b):return a+b,[]).is_empty(), "Ground mask ignored")
	scene.free()
	restored.free()
	if not failed:
		print("PASS building, roof, curve editing, collision, scatter, packed reload")
	quit(1 if failed else 0)
