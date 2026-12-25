extends SceneTree
## Run from the game directory. Only reads transient instances. No scene saves.
func _initialize():
	sample.call_deferred()

func sample():
	var town = load("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for frame in 10:
		await physics_frame
	var system = town.dwellings
	system.resources[system.ROOM] = load(system.ROOM)
	print("HOME,lot,width_m,depth_m,loft,layout,means,trace")
	for lot in system.homes:
		var h = system.homes[lot]
		var scale = h.global_basis.get_scale().abs()
		var style = "剧情铺面"
		var grade = "-"
		var trace = "-"
		if lot != system.SHOP:
			town.player.reset_at(h.to_global(Vector3(0,.24,h.depth*.5)))
			system.advance(town)
			if not h.content:
				push_error("Missing room %d" % lot)
				quit(1)
				return
			style = h.content.layout_style
			grade = str(h.content.household(lot, h.get_meta("wear_grade",-1)).means)
			trace = system.RECORDS.row(lot)[1]
		print("HOME,%d,%.3f,%.3f,%d,%s,%s,%s" % [lot, h.width*scale.x,
			h.depth*scale.z, int(h.loft!=null), style, grade, trace])
	quit()
