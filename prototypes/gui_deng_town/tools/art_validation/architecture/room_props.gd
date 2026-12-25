extends "stage_visibility.gd"

func run():
	var args=OS.get_cmdline_user_args()
	var town=await prepare_scene(args)
	var homes=town.dwellings
	homes.resources[homes.ROOM]=load(homes.ROOM)
	var p=town.player
	var rows={}
	var views={"inn":1,"desk":16,"cabinet":20,"meal":11,"work":18,"tea":50}
	for hour in [14.,23.]:
		for key in views:
			town.clock.hour=hour
			town.set_apparitions_night(hour>20)
			town.update_hillside_lighting()
			var eye=Vector3(-2.2,1.53,-6.14)
			var aim=Vector3(-3.77,.67,-7.58)
			if key!="inn":
				var h=homes.homes[views[key]]
				p.global_position=h.to_global(Vector3(0,.2,h.depth-2.))
				homes.advance(town)
				var base=h.content.desk if key=="desk" else h.content.trace
				var offset=Vector3(1.14,.65,-1.13) if key=="desk" else Vector3(-.92,1.39,-1.55)
				eye=h.to_global(base+offset)
				aim=h.to_global(base+Vector3.UP*(.14 if key=="desk" else .94))
				print(key," ",h.content.furniture_names)
			p.global_position=eye-Vector3.UP*1.36
			homes.advance(town)
			p.camera.global_position=eye
			p.camera.look_at(aim)
			p.camera.fov=63.
			town.visual_budget.update(eye)
			for i in 3:await draw()
			var label=key+("_night" if hour>20 else "")
			rows[label]=record(p.camera,args[0]+"/"+args[1]+"-"+label)
	FileAccess.open(args[0]+"/"+args[1]+".json",FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	Engine.time_scale=1.
	town.queue_free()
	await process_frame
	quit()
