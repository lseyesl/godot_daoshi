extends "res://tools/art_validation/vegetation/study_views.gd"
func run():
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or Sites.legacy:
		push_error("Pass an output directory with the default town trees")
		quit(1)
		return
	var previous=Engine.time_scale
	var scene=await prepare_scene(args)
	var lod=scene.tree_lod
	var p=scene.player
	lod.set_process(false)
	scene.clock.hour=14.
	scene.update_hillside_lighting()
	for key in ["pine","pagoda"]:
		var k=0 if key=="pine" else 1
		var tree=lod.grove._trees.filter(func(t):return Sites.is_landmark(t) and t.get_meta("master_kind")==k)[0]
		var levels=lod.grove.levels_for(tree)
		var bounds=tree.global_transform*levels[0].custom_aabb
		var eye:Vector3=VIEWS[key][0]
		var offset=maxf(0.,bounds.position.x-eye.x)
		# Cross the pine's 8 m boundary. In the confined alley the comparable
		# boundary is inside a house, so walk the visible LOD0 approach instead.
		var z=bounds.end.z+sqrt(64.-offset*offset) if k==0 else 14.35
		var fade=tree.get_node("TreeHandoff")
		var pos=Vector3(eye.x,eye.y,z)
		p.position=pos-Vector3.UP*1.6
		scene.dwellings.advance(scene)
		scene.visual_budget.update(pos)
		for i in 110:p.update_camera()
		lod.update_view(pos+Vector3.BACK*3.)
		for i in 7:
			var point=pos+Vector3.BACK*(.15-.1*i)
			p.camera.global_position=point
			p.camera.look_at(VIEWS[key][1])
			lod.set_process(true)
			lod.grove.update_view(point)
			lod.set_process(false)
			fade.set_process(false)
			if i>2:fade.advance(.07)
			for m in lod.grove._wind.values():m.set_shader_parameter("wind_clock",2.+i*.07)
			await draw()
			print(key," ",i," d ",lod.grove._distance(tree,point)," level ",tree.get_meta("level")," pair ",fade.destination!=null," amount ",fade.coarse)
			record(p.camera,args[0].path_join(key+str(i)))
		for variant in ["side","up"]:
			var x=Vector3(-9.2,3.15,60.) if k==0 else Vector3(-5.3,2.1,1.)
			if variant=="up":x=Vector3(-7.9,3.31,64.1) if k==0 else Vector3(-3.96,2.26,10.66)
			p.camera.global_position=x
			p.camera.look_at(VIEWS[key][1])
			lod.update_view(x)
			scene.visual_budget.update(x)
			for i in 2:await draw()
			record(p.camera,args[0].path_join(key+variant))
	Engine.time_scale=previous
	scene.queue_free()
	await process_frame
	quit()
