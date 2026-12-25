extends SceneTree
## Identical out-and-back residential streaming workload, no disk I/O in timers.
func _initialize():call_deferred("run")

func run():
	var t=load("res://scenes/main.tscn").instantiate()
	t.capture_mouse=false
	root.add_child(t)
	for i in 10:await physics_frame
	t.set_physics_process(false)
	t.player.set_physics_process(false)
	t.player.set_process(false)
	t.sky.frozen=true
	var d=t.dwellings
	d.resources[d.ROOM]=load(d.ROOM)
	var stream=d.has_method("stream")
	var route=[13,40,10,36,10,40,13]
	for lap in 3:
		var times=[]
		var steady=[]
		for id in route:
			var h=d.homes[id]
			t.player.global_position=h.to_global(Vector3(h.entry,.2,1.18))
			for tick in 20:
				var stamp=Time.get_ticks_usec()
				if stream:d.stream(t)
				else:d.advance(t)
				times.append(Time.get_ticks_usec()-stamp)
				if d.near_homes.all(func(home):return home.content!=null):break
				await physics_frame
			assert(d.near_homes.all(func(home):return home.content!=null))
			var start=Time.get_ticks_usec()
			for i in 100:d.advance(t)
			steady.append((Time.get_ticks_usec()-start)/100.)
			await physics_frame
		print("PEAK_US ",times.max())
		print("STREAM ",lap," us ",times," total ",times.reduce(func(a,b):return a+b)," steady_us ",steady.reduce(func(a,b):return a+b)/route.size()," static_MiB ",OS.get_static_memory_usage()/1048576.)
	if DisplayServer.get_name()!="headless":
		var args=OS.get_cmdline_user_args()
		var folder="user://room_bench" if args.is_empty() else args[0]
		if DirAccess.make_dir_recursive_absolute(folder)!=OK:
			push_error("Cannot create "+folder)
			quit(1)
			return
		t.player.model.hide()
		for layer in t.find_children("*","CanvasLayer",true,false):layer.hide()
		# Use a fixed camera independent of the player spring arm and XR.
		var cam=Camera3D.new()
		cam.fov=72.
		t.add_child(cam)
		cam.make_current()
		for id in [13,35,40]:
			var h=d.homes[id]
			t.player.global_position=h.to_global(Vector3(0,.2,1.4))
			d.advance(t)
			cam.global_position=h.to_global(Vector3(0,1.65,1.2))
			cam.look_at(h.to_global(Vector3(-.7,1.1,h.depth-.4)))
			if id==40:
				cam.global_position=h.to_global(Vector3(h.entry,1.7,-4.))
				cam.look_at(h.to_global(Vector3(0,1.6,0)))
			cam.force_update_transform()
			cam.reset_physics_interpolation()
			t.update_hillside_lighting()
			for i in 3:await physics_frame
			var samples=[]
			for i in 7:
				var start=Time.get_ticks_usec()
				RenderingServer.force_draw(false)
				if i>=2:samples.append(Time.get_ticks_usec()-start)
			samples.sort()
			print("DRAW ",id," median_us ",samples[2]," calls ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," tris ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
			if root.get_texture().get_image().save_png(folder.path_join("%d.png"%id))!=OK:
				push_error("Capture failed")
				quit(1)
				return
	t.queue_free()
	await process_frame
	OS.delay_msec(500)
	quit()
