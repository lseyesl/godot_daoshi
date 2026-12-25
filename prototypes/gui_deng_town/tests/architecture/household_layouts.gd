extends "res://tests/architecture/interiors.gd"

# From the open centre, visit the left and right bays with the real player.
const Layout=preload("res://scenes/interiors/household_layout.gd")
func run():
	town=load("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	p=town.player
	await settle(10)
	var homes=town.dwellings
	homes.resources[homes.ROOM]=load(homes.ROOM)
	var types={}
	var signatures={}
	var assigned={}
	for routine in preload("res://scenes/interiors/household_details.gd").ROUTINES.values():
		for id in routine:
			check(id in homes.RECORDS.LOTS and not assigned.has(id) and id not in [19,21,25],"invalid routine %d"%id)
			assigned[id]=true
	check(assigned.size()==homes.RECORDS.LOTS.size()-3,"missing household routine")
	var counts={}
	for lot in homes.RECORDS.LOTS:
		var h=homes.homes[lot]
		p.reset_at(h.to_global(Vector3(0,.24,h.depth*.5)))
		homes.advance(town)
		var room=h.content
		check(room.zones.has("堂屋") and room.zones.size()>=2,"missing bay %d"%lot)
		check(room.get_node("Partitions").get_child_count()>0,"missing contacts %d"%lot)
		if lot in [19,21,25]:
			check_tableau(h,room)
		check_lining(h)
		signatures[lot]=signature(room)
		if lot not in [19,21,25]:
			check(room.layout_style!="原版","unexpected fallback %d"%lot)
		if lot in Layout.PILOTS:
			check(room.layout_style==Layout.PILOTS[lot],"pilot plan %d"%lot)
			check(not room.layout_items.is_empty(),"empty pilot %d"%lot)
		if lot==4:check_overrides(h)
		if lot==35:
			await settle(12)
			for point in [Vector2(.78,2.57),Vector2(.78,.63),Vector2(2.25,.63),Vector2(2.25,2.96),Vector2(0,2.96)]:
				var step=await walk_to(h,point.x,point.y)
				check(Vector2(step.x,step.z).distance_to(point)<.18,"screen circuit %s"%step)
		check(room.resident==homes.RECORDS.row(lot),"resident data %d"%lot)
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
		if lot==25:
			# Approach the half-screen, turn along it, then reach the open medicine drawer.
			for point in [Vector2(.23,1.82),Vector2(-.42,1.57),Vector2(.14,2.83)]:
				var step=await walk_to(home.loft,point.x,point.y)
				check(step.y>2.94 and Vector2(step.x,step.z).distance_to(point)<.18,"screen route %s"%step)
		var back=await walk_to(home.loft,door_x,5.16)
		check(back.z>5. and back.y>2.94,"return past furniture %d"%lot)
	# Layout is streamed with the room. Going back restores exactly one collision set.
	var h=homes.homes[9]
	p.reset_at(h.to_global(Vector3(0,.24,2.)))
	homes.advance(town)
	await settle(5)
	check(h.content.get_node("Partitions").get_parent()==h.content,"orphan partitions")
	check(not homes.homes[35].content,"far room not released")
	# Moving trims must leave with the room even though their parents stay in town.
	for lot in homes.RECORDS.LOTS:
		var home=homes.homes[lot]
		p.reset_at(home.to_global(Vector3(0,.24,2.)))
		homes.advance(town)
		await settle(4)
		check_lining(home)
		check(signature(home.content)==signatures[lot],"changed on return %d"%lot)
		p.reset_at(Vector3(120,2,120))
		homes.advance(town)
		await settle(5)
		for pivot in home.wings+[home.sash]:
			check(not pivot.has_node("InsideFinish"),"unreleased lining %d"%lot)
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
	var volume=[]
	if h.lot==19:
		for part in room.get_node("Partitions").get_children():
			if absf(part.rotation.y)>.1:volume.append(part)
		check(volume.size()==2,"two independently turned seats")
	var corners=[]
	for part in volume:
		for x in [-1,1]:
			for z in [-1,1]:
				corners.append(part.transform*(part.shape.size*Vector3(x,1,z)*.5))
	for child in room.get_children():
		if child is MeshInstance3D and child.mesh:
			for v in child.mesh.get_faces():
				var point=child.transform*v
				if region.has_point(point):count+=1
				if point.y<.60 or point.y>.63:continue
				for i in range(corners.size()-1,-1,-1):
					if point.distance_to(corners[i])<.003:corners.remove_at(i)
	check(corners.is_empty(),"seat collision diverges from visible corners")
	check(count>30,"missing or buried tabletop props %d"%h.lot)

func check_lining(home):
	var grade=home.content.household(home.lot,-1).means
	check(home.get_meta("room_faces",[]).size()==(8 if home.loft else 4),"wall count %d"%home.lot)
	var was_open=home.opened
	var was_vented=home.vented
	home.set_open(true,true)
	home.set_window(true,true)
	for pivot in home.wings+[home.sash]:
		var skin=pivot.get_node_or_null("InsideFinish")
		check(skin!=null,"missing leaf or sash lining %d"%home.lot)
		if skin:
			check(skin.material_override.get_shader_parameter("grade")==grade,"finish grade %d"%home.lot)
			var expected_history={21:1,19:2,25:3}.get(home.lot,0)
			check(skin.material_override.get_shader_parameter("history")==expected_history,"house history %d"%home.lot)
			check(skin.transform==Transform3D.IDENTITY,"trim detached %d"%home.lot)
	home.set_open(was_open,true)
	home.set_window(was_vented,true)

func signature(room):
	var data=[room.trace,room.desk,room.resident]
	for part in room.get_node("Partitions").get_children():
		data.append([part.transform,part.shape.size])
	var contacts=data.size()
	for child in room.get_children():
		if child is MeshInstance3D and child.material_override is ShaderMaterial:
			var arrays=child.mesh.surface_get_arrays(0)
			data.append(hash(arrays[Mesh.ARRAY_VERTEX]))
			data.append(hash(arrays[Mesh.ARRAY_COLOR]))
	check(data.size()==contacts+2,"expected one lined mesh")
	return hash(data)

func check_overrides(h):
	var model=Layout.new()
	var settings=Layout.SETTINGS
	var old_styles=settings.styles.duplicate(true)
	var old_locks=settings.locks.duplicate(true)
	settings.styles[4]="单间混居"
	settings.locks[4]={"main":Vector2(-1.35,.78)}
	check(model.choose(h,"dye","stock",1) and model.style=="单间混居","manual layout")
	if model.items:check(model.items[0].rect.get_center().is_equal_approx(Vector2(-1.35,.78)),"locked centre")
	for pos in [Vector2(h.entry,.8),Vector2(-h.width*.5+.85,h.depth*.5),Vector2(0,100)]:
		settings.locks[4]={"main":pos}
		check(not model.choose(h,"dye","stock",1) and model.items.is_empty(),"unsafe lock %s"%pos)
	settings.locks.erase(4)
	settings.styles[4]="下店上宅"
	check(not model.choose(h,"dye","stock",1),"reject missing loft")
	settings.styles=old_styles
	settings.locks=old_locks
