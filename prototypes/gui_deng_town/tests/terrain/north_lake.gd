extends "res://tests/architecture/interiors.gd"
const Lake=preload("res://scripts/world/north_lake.gd")

func run():
	town=load("res://scenes/main.tscn").instantiate()
	var valley=town.get_node("Valley")
	if "fallback" in OS.get_cmdline_user_args():valley.use_terrain_3d=false
	root.add_child(town)
	p=town.player
	await settle(10)
	var lake=valley.get_node("NorthLake")
	if valley.terrain:check(not valley.terrain.show_checkered,"terrain debug overlay")
	check(lake.get_node("Landing").global_position.z==-70.,"Landing marker")
	check(valley.height(-6,-79)<-3.,"lake bed")
	var profile=valley.main_river.width_profile
	var curve=valley.main_river.curve
	var t=curve.get_closest_offset(Vector3(valley.river(-79),-.89,-79))/curve.get_baked_length()
	check(profile.sample(t)*valley.main_river.width>50.,"river expansion")
	# Sample inside triangles. A ray on a shared heightfield vertex can miss both faces.
	for point in [Vector3(-13.16,0,-73.32),Vector3(3.47,0,-82.28),Vector3(-17.14,0,-78.68)]:
		var query=PhysicsRayQueryParameters3D.create(point+Vector3.UP*40,point-Vector3.UP*8,1)
		var bed=p.get_world_3d().direct_space_state.intersect_ray(query)
		check(not bed.is_empty() and bed.position.y< -2.,"lake bed missing at "+str(point)+" "+str(bed))
		if valley.terrain and not bed.is_empty():
			check(absf(bed.position.y-valley.height(point.x,point.z))<.08,"collision mismatch at "+str(point))
	p.reset_at(Vector3(-9,.24,-36))
	await settle(20)
	var route=Lake.PATH.duplicate()
	route.append(Vector2(-13,-65))
	route.append(Vector2(-13,-70))
	# A 7.2 m uphill leg can exhaust walk_to's 390-frame input budget.
	# Walk the same centreline continuously and check both halves independently.
	for i in range(route.size()-1,0,-1):
		if route[i].distance_to(route[i-1])>6.:
			route.insert(i,route[i].lerp(route[i-1],.5))
	for direction in 2:
		for point in route:
			var pos=await walk_to(valley,point.x,point.y)
			print("Walk ",point," -> ",pos)
			var datum=preload("res://scripts/street_profile.gd").surface(point,valley) if point.y> -56. else 0.
			if Vector2(pos.x,pos.z).distance_to(point)>.45 or absf(pos.y-datum)>.43:
				check(false,"unreachable "+str(point))
				for i in p.get_slide_collision_count():print(p.get_slide_collision(i).get_collider().get_path())
				quit(1)
				return
		if direction==0:
			var safe=valley.last_safe
			p.global_position=Vector3(-13,-1.21,-72)
			valley.check_bounds(p)
			check(p.global_position.distance_to(safe)<.65 and safe.z< -67,"dry jetty recovery")
			check(valley.main_river._age==0.,"lake ripple")
			route.reverse()
	print("North lake failures ",errors)
	town.queue_free()
	for i in 5:await process_frame
	OS.delay_msec(300)
	quit(int(errors>0))
