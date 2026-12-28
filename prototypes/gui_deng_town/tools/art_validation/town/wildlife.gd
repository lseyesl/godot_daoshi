extends SceneTree
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	var out=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var t=load("res://scenes/main.tscn").instantiate()
	root.add_child(t)
	for i in 6:await physics_frame
	t.set_physics_process(false)
	var p=t.player
	p.set_physics_process(false)
	p.set_process(false)
	p.hide()
	for layer in t.find_children("*","CanvasLayer",true,false):layer.hide()
	var w=t.wildlife
	t.sky.rain=0.
	t.sky.frozen=true
	t.clock.cue_remaining=0.
	var rows=["view,enabled,draw_calls,triangles,update_us_mean"]
	for row in [
		["crow",0,12.,Vector3(.71,.71,2.28),.21],
		["sparrow",1,12.,Vector3(.63,.5,1.55),.12],
		["cat",w.habitats.find(w.cat),14.,Vector3(-.55,.49,1.15),.26],
		["rat",3,21.,Vector3(1.3,.56,.83),.075],
		["moth",4,21.,Vector3(.52,.02,1.08),0.],
		["fish",11,14.,Vector3(.62,2.42,.92),0.],
		["frog",13,15.,Vector3(1.04,.65,.87),0.],
		["firefly",10,21.,Vector3(1.,1.1,3.2),0.],
		["bat",14,18.7,Vector3(-2.3,.7,1.7),0.],
		["inn",6,21.,Vector3(2.34,-.67,1.16),-.19],
		["gate",0,12.,Vector3(.6,1.58,5.),.48]]:
		if args.size()>1 and row[0] not in args:continue
		var h=w.habitats[row[1]]
		print(row[0]," ",h.species," ",h.position)
		var at=h.global_position
		t.clock.hour=row[2]
		t.set_apparitions_night(t.clock.is_night())
		p.position=at+row[3].normalized()*4.5
		p.camera.global_position=at+row[3]
		p.camera.look_at(at+Vector3.UP*row[4])
		if t.tree_lod:t.tree_lod.update_view(p.camera.global_position)
		t.update_hillside_lighting()
		for group in w.habitats:
			group.fright=99.
			group.elapsed=1.2
		w.events.cooldown=9999.
		for enabled in [false,true]:
			await physics_frame
			w.enabled=enabled
			w.advance(.1)
			var start=Time.get_ticks_usec()
			for j in 120:w.advance(1./60.)
			var avg=(Time.get_ticks_usec()-start)/120.
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			rows.append("%s,%s,%d,%d,%.3f"%[row[0],enabled,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),avg])
			if enabled or row[0]=="gate":root.get_texture().get_image().save_png(out.path_join(row[0]+("" if enabled else "_off")+".png"))
	var f=FileAccess.open(out.path_join("perf.csv"),FileAccess.WRITE)
	f.store_string("\n".join(rows)+"\n")
	f.close()
	t.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit()
