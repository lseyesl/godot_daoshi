extends "res://tests/architecture/interiors.gd"

# From the open centre, visit the left and right bays with the real player.
func run():
	town=load("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	p=town.player
	await settle(10)
	var homes=town.dwellings
	homes.resources[homes.ROOM]=load(homes.ROOM)
	var types={}
	var counts={}
	for lot in homes.RECORDS.LOTS:
		var h=homes.homes[lot]
		p.reset_at(h.to_global(Vector3(0,.24,h.depth*.5)))
		homes.advance(town)
		var room=h.content
		check(room.zones.has("堂屋") and room.zones.size()>=2,"missing bay %d"%lot)
		check(room.get_node("Partitions").get_child_count()>0,"missing contacts %d"%lot)
		if lot in [19,21,25]:check_tableau(h,room)
		types[room.resident[0]]=true
		for zone in room.zones:counts[zone]=counts.get(zone,0)+1
		print("LAYOUT ",lot," ",room.resident[1]," ",",".join(room.zones))
		if lot not in [7,9,10,11,17,19,22,25,35]:continue
		await settle(16)
		var target=Vector2(-h.width*.5+1.29,minf(h.depth*.5,1.91))
		var near=await walk_to(h,target.x,target.y)
		check(Vector2(near.x,near.z).distance_to(target)<.18,"left bay %d %s"%[lot,near])
		var hall=await walk_to(h,0.,h.depth*.5)
		check(absf(hall.x)<.17 and hall.y<.23,"return to hall %d"%lot)
		if lot in [19,35]:
			var right=await walk_to(h,h.width*.5-.99,2.98)
			check(right.x>h.width*.5-1.15,"right bay %d %s"%[lot,right])
		if lot==19:
			var around=await walk_to(h,1.24,4.12)
			check(around.z>3.96 and absf(around.x-1.24)<.16,"pass pulled stool %s"%around)
	# Approach the new furniture through the upstairs doorway, then turn back.
	for lot in [21,25]:
		var home=homes.homes[lot]
		var door_x=home.width*.5-home.loft.EDGE-.605
		p.reset_at(home.loft.to_global(Vector3(door_x,3.1,5.16)))
		homes.advance(town)
		await settle(16)
		var target=Vector2(-.344,1.43) if lot==21 else Vector2(-.48,3.14)
		var reached=await walk_to(home.loft,target.x,target.y)
		check(reached.y>2.94 and Vector2(reached.x,reached.z).distance_to(target)<.18,"upper sample %d %s"%[lot,reached])
		var back=await walk_to(home.loft,door_x,5.16)
		check(back.z>5. and back.y>2.94,"return past furniture %d"%lot)
	# Layout is streamed with the room. Going back restores exactly one collision set.
	var h=homes.homes[9]
	p.reset_at(h.to_global(Vector3(0,.24,2.)))
	homes.advance(town)
	await settle(5)
	check(h.content.get_node("Partitions").get_parent()==h.content,"orphan partitions")
	check(not homes.homes[35].content,"far room not released")
	print(counts," types ",types.size())
	for zone in ["厨房","卧室","储藏间","作坊","供具间"]:check(counts.has(zone),zone)
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	print("Household errors ",errors)
	quit(int(errors>0))

# Meshes are combined, so check the actual finished surface against the support.
func check_tableau(h,room):
	var grade={21:0,19:1,25:2}
	check(room.household(h.lot,-1).means==grade[h.lot],"household grade %d"%h.lot)
	var region:AABB
	match h.lot:
		21: # Sleeves above the quilt, within the bed frame.
			region=AABB(h.loft.transform*Vector3(-h.width*.5+.59,3.71,3.32),Vector3(.38,.079,.66))
		25: # Open book on the lacquered desk.
			region=AABB(h.loft.transform*Vector3(-h.width*.5+.57,3.87,2.87),Vector3(.52,.068,.64))
		19: # Shared plate between the bowls.
			region=AABB(Vector3(-.639,.945,h.depth-1.1),Vector3(.326,.11,.33))
	var count=0
	for child in room.get_children():
		if child is MeshInstance3D and child.mesh:
			for v in child.mesh.get_faces():
				if region.has_point(child.transform*v):count+=1
	check(count>30,"missing or buried tabletop props %d"%h.lot)
