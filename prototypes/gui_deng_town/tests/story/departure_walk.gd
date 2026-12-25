extends "res://tests/architecture/interiors.gd"

func run():
	town=load("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	p=town.player
	await settle(8)
	town.arrived=true
	town.clock.hour=14.
	var d=town.dwellings
	var h=d.homes[35]
	p.reset_at(h.to_global(Vector3(h.entry,.65-h.rise,-1.2)))
	p.orbit_yaw=h.global_rotation.y+PI
	await settle(40)
	check(town.request_interaction("home/35/door"),"open")
	await settle(20)
	await walk_to(h,h.entry,1.33)
	await settle(90)
	check(d.inside==35 and d.departures.pending.has(35),"visit")
	check(not h.content.has_node("DepartureTrace"),"first visit")
	await walk_to(h,h.entry,-1.68)
	var street=await walk_to(h,-5.4,-3.72)
	await settle(30)
	check(not d.inside and street.length()>3.5,"street "+str(street))
	check(h.content.has_node("DepartureTrace"),"away "+str(h.to_local(p.camera.global_position)))
	await walk_to(h,h.entry,-1.68)
	await walk_to(h,h.entry,1.33)
	check(d.inside==35 and h.content.has_node("DepartureTrace"),"return")
	print("Controller walk 35, street ",street," return ",h.to_local(p.global_position)," errors ",errors)
	town.queue_free()
	await process_frame
	OS.delay_msec(650)
	quit(int(errors>0))
