extends "res://tests/architecture/interiors.gd"
## Start each expedition on the street. Use the live controller and door interactions.
func visit(h,x,z):
	var at=await walk_to(h,x,z)
	print(h.name," ",at)
	check(Vector2(at.x-x,at.z-z).length()<.22,"blocked at %s toward %s"%[at,Vector2(x,z)])

func enter(h):
	p.orbit_yaw=h.global_rotation.y+PI
	await settle(18)
	check(town.request_interaction("home/%d/door"%h.lot),"door %d"%h.lot)
	await settle(23)
	await visit(h,h.entry,1.33)
	check(p.in_dwelling,"inside %d"%h.lot)
	if not h.content:return
	if h.lot!=15:check(h.content.layout_style=="前店后宅","%d %s"%[h.lot,h.content.layout_style])
	await visit(h,h.width*.5-1.57,h.depth-.86)
	check(town.request_interaction("home/%d/trace"%h.lot),"trace %d"%h.lot)
	await visit(h,h.entry,1.33)
	await visit(h,h.entry,-1.12)

func run():
	town=load("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	p=town.player
	await settle(10)
	var stage=town.get_node("Town/Terraces/OperaStage")
	check(stage.has_node("OperaSilk"),"painted scenery")
	var fixtures=[]
	for light in town.ambience_driver.fixtures:
		if light.global_position.distance_to(stage.to_global(Vector3(0,3.1,5.51)))<3.5:
			fixtures.append(light)
	check(fixtures.size()==2,"paired footway lights")
	for lamp in fixtures:check(not lamp.shadow_enabled and lamp.distance_fade_enabled,"lamp budget")
	var homes=town.dwellings.homes
	p.reset_at(Vector3(-9,.32,-36))
	await settle(20)
	await visit(stage,-2.14,8.74)
	await visit(stage,-2.14,3.6)
	check(absf(stage.to_local(p.position).y)<.08,"on deck")
	await visit(stage,-2.,1.12)
	await visit(stage,0.,1.12)
	await enter(homes[15])
	await visit(stage,2.,1.12)
	await visit(stage,2.14,3.63)
	await visit(stage,2.14,8.74)
	check(p.position.y<.15,"off deck")
	for lot in [16,32]:
		var h=homes[lot]
		var start=h.to_global(Vector3(h.entry,.65-h.rise,-maxf(1.25,h.approach_length+.25)))
		p.reset_at(start)
		await settle(28)
		await visit(h,h.entry,-1.12)
		await enter(h)
	# Reverse the approach in darkness. The doorway stays open after the first visit.
	town.clock.hour=0.
	town.update_hillside_lighting()
	p.reset_at(Vector3(-9,.32,-36))
	await settle(20)
	await visit(stage,2.14,8.74)
	await visit(stage,2.14,3.6)
	await visit(stage,2.,1.12)
	await visit(stage,-2.,1.12)
	await visit(stage,-2.14,3.6)
	await visit(stage,-2.14,8.74)
	check(town.visual_budget.pin_details(),"All baked district meshes load")
	var saved=0
	town.visual_budget.update(stage.to_global(Vector3(0,1.6,2.93)))
	for part in stage.get_parent().find_children("Joinery_*","MeshInstance3D",false,false):
		if part.mesh==part.get_meta("distant_tiles"):
			saved+=part.get_meta("full_tiles").surface_get_array_index_len(0)-part.mesh.surface_get_array_index_len(0)
	check(saved>0,"distant static window geometry")
	print("North market failures ",errors)
	town.queue_free()
	await process_frame
	quit(int(errors>0))
