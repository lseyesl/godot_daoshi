extends "res://tests/architecture/interiors.gd"
## Use the player capsule both ways. Reset only between isolated buildings.
func route(stair,lot):
	var x=stair.lane
	if lot==1:
		p.reset_at(stair.to_global(Vector3(-3.45,.09,4.5)))
		await settle(16)
		await walk_to(stair,-2.85,1.57)
		await walk_to(stair,-.49,1.57)
		await walk_to(stair,-.35,.74)
	else:
		var h=town.dwellings.homes[lot]
		h.set_open(true,true)
		p.reset_at(stair.to_global(Vector3(h.entry,.12,-.44)))
		await settle(16)
		await walk_to(stair,h.entry,1.)
	var start=await walk_to(stair,x,1.04)
	check(absf(start.x-x)<.13 and absf(start.z-1.04)<.13,"stair access %d %s"%[lot,start])
	var middle=await walk_to(stair,x,3.125)
	check(middle.y>1.35 and middle.y<1.8,"mid flight %d %s"%[lot,middle])
	var top=await walk_to(stair,x,5.27)
	check(absf(top.y-3.)<.06 and top.z>5.05,"ascent %d %s"%[lot,top])
	check(town.player.in_dwelling and town.dwellings.rain.covered,"shelter on floor %d"%lot)
	if lot!=1:
		check(town.dwellings.inside==lot and town.dwellings.rain.covered,"upstairs shelter")
		check(not town.choose_target().begins_with("home/"),"downstairs prompt")
	var across=await walk_to(stair,x-1.37,5.27)
	check(across.x<x-1.12 and across.y>2.95,"landing %d %s"%[lot,across])
	var room=await walk_to(stair,x-1.37,2.4)
	check(room.z<2.63 and room.y>2.95,"walkable upper floor %d %s"%[lot,room])
	await walk_to(stair,x-1.37,5.27)
	await walk_to(stair,x,5.27)
	var foot=await walk_to(stair,x,.94)
	check(foot.z<1.12 and absf(foot.y)<.06,"descent %d %s"%[lot,foot])
	print(lot," top ",top," return ",foot)

func run():
	town=load("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	p=town.player
	await settle(10)
	await route(town.get_node("Town/Architecture/Loft"),1)
	var count=0
	for h in town.dwellings.homes.values():
		if h.loft:
			await route(h.loft,h.lot)
			count+=1
	check(count==12,"two storey inventory")
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	print("Loft failures ",errors)
	quit(int(errors>0))
