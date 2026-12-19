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
