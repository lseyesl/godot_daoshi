extends SceneTree

var failed := false

func _initialize():
	call_deferred("run")

func check(ok: bool, label: String):
	if not ok:
		failed = true
		push_error(label)

func settle():
	for i in 4:
		await physics_frame

func audit_layout(scene):
	var lane = scene.get_node("Lane")
	var street = scene.get_node("Street")
	var polygon = street.path_outline(lane,0)
	check(lane._faces.size()>0 and lane._cuts.size()==1,"Intersection missing")
	for i in range(0,lane._faces.size(),3):
		var centre = (lane._faces[i]+lane._faces[i+1]+lane._faces[i+2])/3
		check(not Geometry2D.is_point_in_polygon(Vector2(centre.x,centre.z),polygon),"Overlapping pavement")
	for id in ["Moss","Leaves","Shards","Rubble"]:
		var node = scene.get_node(id)
		var barriers = node._obstacles()
		check(barriers.size()==4,"Expected a building, two paths and a river")
		var batches = node.placements()
		var total := 0
		for mesh in batches:
			var bounds = mesh.get_aabb()
			var extent = bounds.position.abs().max(bounds.end.abs())
			for tr in batches[mesh]:
				var point = Vector2(tr.origin.x,tr.origin.z)
				var radius = Vector2(extent.x,extent.z).length()*tr.basis.x.length()
				for poly in barriers:
					check(not Geometry2D.is_point_in_polygon(point,poly),"Inside footprint "+id)
					for i in poly.size():
						var q = Geometry2D.get_closest_point_to_segment(point,poly[i-1],poly[i])
						if point.distance_to(q)+0.0001 < radius+node.clearance:
							check(false,"Margins "+id)
							return
				total += 1
		check(total > 0 and total <= node.count, "Invalid quantity "+id)
		print(id," ",total)

func run():
	var scene = preload("res://examples/architecture/abandoned_inn.tscn").instantiate()
	root.add_child(scene)
	await settle()
	audit_layout(scene)
	var p = preload("res://scripts/player.gd").new()
	scene.add_child(p)
	p.reset_at(Vector3(0,0.05,5))
	await settle()
	for target in [Vector3(0.85,0,9),Vector3(5,0,9),Vector3(10,1.26,10.4),Vector3(12.8,1.245,10.4),
			Vector3(10,1.26,10.4),Vector3(5,0,9),Vector3(-5,0,9.6)]:
		Input.action_press("move_forward")
		for step in 770:
			var dir = target-p.position
			dir.y = 0
			if dir.length()<0.07:
				break
			p.orbit_yaw = atan2(-dir.x,-dir.z)
			await physics_frame
		Input.action_release("move_forward")
		for i in 6:
			await physics_frame
		print("Reached ",p.position)
		check(p.position.distance_to(target)<0.19,"Blocked "+str(target))
		if failed:
			break
	p.free()
	var old = scene.get_node("Rubble")._output.get_instance_id()
	scene.get_node("Inn").bay_width = 3.6
	scene.get_node("Street").width = 3.7
	scene.get_node("Canal").position.x += 0.45
	await settle()
	check(scene.get_node("Rubble")._output.get_instance_id()!=old,"No automatic update")
	audit_layout(scene)
	var street = scene.get_node("Street")
	scene.get_node("Ground").position.y += 0.31
	await settle()
	street.rebuild()
	check(absf(street._faces[0].y-0.31)<0.005,"Ground height projection")
	scene.get_node("Lane").join_paths = false
	await settle()
	check(street._openings.is_empty(),"Disconnected road still cutting curb")
	scene.free()
	if not failed:
		print("PASS junction, steps, landing, clearance, layout updates and terrain projection")
	quit(1 if failed else 0)
