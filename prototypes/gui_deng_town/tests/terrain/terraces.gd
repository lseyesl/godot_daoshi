extends SceneTree
const PLAN = preload("res://terrain/plan.gd")
const FIELD = preload("res://terrain/terraces.gd")
var errors=0
func _initialize():
	call_deferred("run")

func check(valid,what):
	if not valid:
		errors+=1
		push_error(what)

func run():
	var n=preload("res://scenes/main.tscn").instantiate()
	root.add_child(n)
	var p=n.player
	for j in 6:await physics_frame
	for creek in n.get_node("Town/TempleHillside").channels:
		check(creek.cross_section==0,"Brook width must follow bends")
	var streets=n.get_node("Town/Terraces")
	var shop=streets.get_node("PaperLanternWorkshop").global_position
	var interior=AABB(shop-Vector3(2.4,0,2.3),Vector3(4.8,3.4,4.6))
	for tree in streets.find_children("*","MeshInstance3D",true,false):
		if tree.has_meta("master_kind"):
			for mesh in preload("res://scripts/world/masters/catalog.gd").load_levels(tree.get_meta("master_kind")):
				check(not interior.intersects(tree.global_transform*mesh.get_aabb()),"Master canopy intrusion")
		elif tree.mesh and tree.mesh.has_meta("tree_recipe"):
			check(not interior.intersects(tree.global_transform*tree.mesh.get_aabb()),"Workshop canopy intrusion")
	for x in range(-35,-10):
		check(absf(FIELD.street(x,0.)-FIELD.street(x+1,0.))<.2,"West street too steep")
	var plots=streets.plots
	var parcels=PLAN.BUILDINGS.filter(func(b):return b.id not in [1,30])
	check(plots.size()==parcels.size(),"Missing generated lot")
	check(plots.size()==48,"Occupied plots excluding inn and workshop")
	for i in plots.size():
		var roof=plots[i]
		var lot=parcels[i]
		var h=streets.homes[lot.id]
		check(is_equal_approx(h.width,lot.width) and is_equal_approx(h.depth,lot.depth),"Wall dimensions %d"%lot.id)
		check((h.loft!=null)==(lot.floors==2),"Storeys %d"%lot.id)
		var clear=h.blocker.shape.size.x
		check(clear>=1.5 and clear<=2.2 and is_equal_approx(clear,h.half_clearance*2.),"Door width %d"%lot.id)
		check(Vector2(h.position.x,h.position.z).distance_to(Vector2(lot.front[0],lot.front[1]))<.001,"Front wall %d"%lot.id)
		check(roof[0].distance_to(roof[1])>=4.45,"Compressed house frontage")
		for v in roof:
			var banks=FIELD.banks(v.y)
			check(v.x<banks.x or v.x>banks.y,"Roof across quay %d"%lot.id)
		for j in i:
			check(Geometry2D.intersect_polygons(roof,plots[j]).is_empty(),"Overlapping roofs %d/%d"%[lot.id,parcels[j].id])
	var ends=FIELD.banks(-22.5)
	check(ends.y-ends.x>9.,"Bridge too narrow")
	# Walk both directions at the gate, east bank and courtyard links.
	var reverse=["入镇街","井巷","东岸渡巷","水磨巷","染坊后门","南院东街","茶铺弄","织院巷","药市街","药铺后弄","戏衣巷"]
	# Include the approach and exit on adjoining streets. A spawn at the
	# junction would miss a snag while turning off the main pavement.
	var links={
		"茶铺弄":[[-15.85,16.65],[-6,6]],
		"染坊后门":[[26,-19],[14,-22.5]],
		"织院巷":[[-13,-16],[1,-29]],
		"药市街":[[-9,-40.75],[-24.37,-48.73]],
		"药铺后弄":[[-17.7,-47.2],[-15.71,-40.44]],
	}
	var edges=[]
	for road in PLAN.ROADS:
		for j in range(1,road[2].size()):
			edges.append([road[2][j-1],road[2][j]])
			edges.append([road[2][j],road[2][j-1]])
	var walks=[]
	for r in PLAN.ROADS:
		if r[0]=="桥与东街":continue # Covered by valley_route and story_walk.
		var route=r[2].duplicate()
		if links.has(r[0]):
			var link=links[r[0]]
			check([link[0],route.front()] in edges and [route.back(),link[1]] in edges,"Disconnected courtyard "+r[0])
			route.push_front(link[0])
			route.append(link[1])
		walks.append([r[0],route])
		if r[0] in reverse:
			var back=route.duplicate()
			back.reverse()
			walks.append([r[0]+" reverse",back])
			reverse.erase(r[0])
	check(reverse.is_empty(),"Missing walks "+str(reverse))
	for walk in walks:
		var points=walk[1]
		var a=points[0]
		p.reset_at(Vector3(a[0],FIELD.street(a[0],a[1])+.22,a[1]))
		for j in 20:await physics_frame
		Input.action_press("move_forward")
		Input.action_press("run")
		var passed=true
		for z in points:
			for j in 520:
				var delta=Vector2(z[0]-p.position.x,z[1]-p.position.z)
				if delta.length()<.18:break
				p.orbit_yaw=atan2(-delta.x,-delta.y)
				await physics_frame
				if j==519:
					check(false,"%s stuck %s toward %s"%[walk[0],p.position,z])
					passed=false
			if not passed:break
		if passed:print("PASS ",walk[0])
		Input.action_release("move_forward")
		Input.action_release("run")
	for pair in [[Vector3(.65,.14,-8.5),Vector2(-2.76,-8.5)],[Vector3(-7.25,.18,3),Vector2(-7.25,-.6)],[Vector3(14,.18,-29),Vector2(11.6,-29)]]:
		p.reset_at(pair[0])
		for j in 15:await physics_frame
		Input.action_press("move_forward")
		for j in 400:
			var diff=pair[1]-Vector2(p.position.x,p.position.z)
			if diff.length()<.12:break
			p.orbit_yaw=atan2(-diff.x,-diff.y)
			await physics_frame
			if j==399:check(false,"Entry blocked at %s"%p.position)
		Input.action_release("move_forward")
	for q in [["ledger",-2.8,-8.45],["letter",-9.,-10.4],["old_lantern",-8.24,-10.98],["hook",3.7,-22.6]]:
		p.reset_at(Vector3(q[1],.14,q[2]))
		for j in 18:await physics_frame
		if q[0]=="ledger":
			var key=InputEventKey.new()
			key.keycode=KEY_Q
			key.pressed=true
			p._unhandled_input(key)
			for j in 42:await physics_frame
			check(p.shoulder<-.93 and p.camera.fov<56.,"Interior shoulder and FOV")
			var rb=InputEventJoypadButton.new()
			rb.button_index=JOY_BUTTON_RIGHT_SHOULDER
			rb.pressed=true
			p._unhandled_input(rb)
			for j in 42:await physics_frame
			check(p.shoulder>.93,"Controller shoulder")
		print(q[0]," ",p.position," ",n.choose_target())
		check(n.choose_target()==q[0],"Missing interaction "+q[0])
		if n.choose_target()==q[0]:n.interact(q[0])
	check(n.ritual_done,"Ritual incomplete")
	check(n.echo_time>=0 and not n.echo_caption.text.is_empty(),"Missing ledger echo")
	for j in 430:await physics_frame
	check(n.echoes==2 and n.echo_caption.text.is_empty(),"Threshold echo timing")
	check(not p.unease and is_equal_approx(n.desk_light.light_energy,1.1),"Echo cleanup")
	n.interact("ledger")
	check(n.echo_time<0,"Duplicate ledger event")
	print("PASS ledger reveal, two steps, light recovery and one-shot guard")
	for shot in [["C",Vector3(50,11.5,-44.8),Vector3(78.5,10,-57)],["D",Vector3(64.5,13,-48.75),Vector3(80,15,-57)],["I",Vector3(94.5,23,-52.5),Vector3(103.5,24,-57)]]:
		p.reset_at(shot[1]+Vector3.UP*.14)
		var v=shot[2]-shot[1]
		p.orbit_yaw=atan2(-v.x,-v.z)
		p.orbit_pitch=asin(v.normalized().y)-.12
		if shot[0]=="D":p.orbit_yaw=-.902;p.orbit_pitch=-.08
		if shot[0]=="I":p.orbit_yaw=-1.337;p.orbit_pitch=-.08
		for j in 25:await physics_frame
		var counts=[]
		for j in [6,3]:
			var seen=0
			for k in 20:
				for col in range(-4,5):
					var dest=n.hillside.field.stream[j-1].lerp(n.hillside.field.stream[j],(k+.5)/20.)+Vector3(0,0,col*.45)
					var ray=PhysicsRayQueryParameters3D.create(p.camera.position,dest)
					if p.camera.is_position_in_frustum(dest) and p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():seen+=1
			counts.append(seen)
		print(shot[0]," ",p.position," ",p.camera.position," ",counts)
		match shot[0]:
			"C":check(counts[0]>10 and counts[0]<120,"Bamboo opening")
			"D":check(counts[0]>=140 and counts[1]>=100,"Pavilion sightlines")
			"I":check(counts[1]>=105,"Upper falls sightline")
	n.set_physics_process(false)
	for night in [true,false]:
		n.clock.hour = 17.999 if night else 5.999
		n.clock.advance(.2)
		n.update_hillside_lighting()
		check(n.clock.is_night()==night and not n.sky.autonomous,"Clock authority")
		check(n.clock.evening_drum.playing==night and n.clock.morning_bell.playing!=night,"Bell/drum handoff")
		for ghost in n.apparitions.get_children():check(ghost.night_active==night,"Ghost phase")
		check(n.innkeeper.night_active==night,"Innkeeper phase")
	if not errors:print("PASS ",PLAN.ROADS.size()-1," lanes, inn, paper shop, dock, ritual, three viewpoints and ghost phases")
	n.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit(1 if errors else 0)
