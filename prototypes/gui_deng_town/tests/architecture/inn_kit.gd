extends SceneTree

var failed := false

func _initialize():
	call_deferred("run")

func check(ok: bool, label: String):
	if not ok:
		failed = true
		push_error(label)

func run():
	var scene = preload("res://examples/architecture/abandoned_inn.tscn").instantiate()
	root.add_child(scene)
	var inn = scene.get_node("Inn")
	var roof = inn.get_node("Roof")
	var p = preload("res://scripts/player.gd").new()
	scene.add_child(p)
	p.reset_at(Vector3(0,0.05,7))
	for i in 8:
		await physics_frame
	check(roof.position.is_equal_approx(Vector3.UP*6.4) and is_equal_approx(roof.span,10.2),"Roof fitting")
	var route := [Vector3(0,0,3.21),Vector3(4.16,0,3.21),Vector3(4.16,3.2,-3.18),
		Vector3(1.5,3.2,-3.18),Vector3(4.16,3.2,-3.18),Vector3(4.16,0,3.21),
		Vector3(0,0,3.21),Vector3(0,0,6)]
	for target in route:
		Input.action_press("move_forward")
		for step in 600:
			var dir = target-p.position
			dir.y = 0
			if dir.length() < 0.06:
				break
			p.orbit_yaw = atan2(-dir.x,-dir.z)
			await physics_frame
		Input.action_release("move_forward")
		for i in 6:
			await physics_frame
		print("Reached ",p.position)
		check(p.position.distance_to(target)<0.21,"Blocked toward "+str(target))
		if failed:
			break
	p.free()
	for style in 5:
		inn.style = style
		inn.apply_preset()
		roof.form = style
		await process_frame
		await process_frame
		check(is_equal_approx(roof.depth,inn.depth) and is_equal_approx(roof.position.y,inn.storey*inn.floors),"Preset fit")
		var mesh = roof._output.get_child(-1).mesh
		for v in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if not v.is_finite():
				check(false,"Invalid vertex")
				break
	inn.exterior_only = true
	await process_frame
	check(inn._output.has_node("Closed") and not inn._output.has_node("Floor"),"Exterior mode")
	scene.free()
	if not failed:
		print("PASS inn entry, staircase up and down, five presets, roof forms and sealed shell")
	quit(1 if failed else 0)
