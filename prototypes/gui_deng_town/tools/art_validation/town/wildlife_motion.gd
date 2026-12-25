extends SceneTree
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	var out=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var t=load("res://scenes/main.tscn").instantiate()
	t.capture_mouse=false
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
	var index=0
	var trace=FileAccess.open(out.path_join("tracks.csv"),FileAccess.WRITE)
	trace.store_line("shot,frame,animal,x,y,z,meals")
	var shots=["bridge","inn","crossing"]
	if "corner" in args:shots=["corner"]
	var render=DisplayServer.get_name()!="headless"
	var first=int(args[2]) if args.size()>2 else 0
	for shot in shots:
		var h=w.cat if shot=="bridge" else w.habitats[3]
		var at=h.global_position
		var offset=Vector3(-.63,.66,1.58) if shot=="bridge" else Vector3(1.65,.95,.94)
		var focus=Vector3(-.28,.19,-.49) if shot=="bridge" else Vector3(0,.075,.31)
		if shot=="corner":
			at+=Vector3(-1.30,0,-.45)
			offset=Vector3(.31,2.18,2.12)
			p.camera.far=10.
			focus=Vector3(0,.07,.37)
			h.count=1
			h.radius=0.
			h.global_position=at+Vector3(.68,0,-.34)
			h.food_points=PackedVector3Array([Vector3(-1.34,0,0)])
			h.rebuild()
		t.clock.hour=14. if shot=="bridge" else 21.
		t.set_apparitions_night(t.clock.is_night())
		p.camera.global_position=at+offset
		p.camera.look_at(at+focus)
		if t.tree_lod:t.tree_lod.update_view(p.camera.global_position)
		t.update_hillside_lighting()
		w.events.cooldown=9999.
		h.motion.reset(h)
		h.near=false
		h.fright=99.
		h.elapsed=0.
		if shot=="corner":h.motion.agents[0].delay=0.
		if shot=="crossing":
			# Runtime-only encounter on the existing inn paving. Same geometry, two groups.
			for side in [-1,1]:
				var group=h if side<0 else w.habitat("rat",at,1,0.,Vector3.BACK,1.17)
				group.count=1
				group.radius=0.
				group.global_position=at+Vector3(.06*side,0,.65*side+.24)
				group.food_points=PackedVector3Array([Vector3(-.12*side,0,-1.3*side)])
				group.rebuild()
				group.motion.agents[0].delay=0.
		var minimum=INF
		print("SHOT ",shot," ",index)
		for frame in (168 if shot=="corner" else (60 if shot=="crossing" else 45)):
			if index==0 or index>=first:await physics_frame
			for sub in (5 if shot=="corner" else 4):
				var sec=(frame*4+sub)/60.
				var dist=4.6 if shot in ["crossing","corner"] else 4.1-1.9*smoothstep(.46,1.38,sec)
				p.global_position=at+Vector3(0,0,dist)
				p.camera.global_position=at+offset
				w.advance(1./60.)
				if shot=="crossing":
					var other=w.habitats.back()
					minimum=minf(minimum,h.to_global(h.motion.centers[0]).distance_to(other.to_global(other.motion.centers[0])))
			if render and index>=first:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out.path_join("%04d.png"%index))
			var groups=[h,w.habitats.back()] if shot=="crossing" else [h]
			var id=0
			for group in groups:
				for center in group.motion.centers:
					var point=group.to_global(center)-at
					trace.store_line("%s,%d,%d,%.5f,%.5f,%.5f,%d"%[shot,frame,id,point.x,point.y,point.z,group.motion.meals])
					id+=1
			if frame%15==0:print(shot," ",frame," ",h.motion.centers[0]," meals ",h.motion.meals)
			index+=1
		print(shot," final ",h.motion.centers[0]," meals ",h.motion.meals," minimum ",minimum)
		if "contacts" in h.motion:print("contacts ",h.motion.contacts," routes ",h.motion.agents[0].terrain.solved," cross ",h.motion.cross_yields)
	trace.close()
	t.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit()
