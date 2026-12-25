extends SceneTree

func _initialize():call_deferred("run")

func run():
	var args=OS.get_cmdline_user_args()
	var folder=args[0] if not args.is_empty() else "user://town-shots"
	DirAccess.make_dir_recursive_absolute(folder)
	var t=load("res://scenes/main.tscn").instantiate()
	t.capture_mouse=false
	root.add_child(t)
	for i in 10:await physics_frame
	t.set_physics_process(false)
	t.player.set_physics_process(false)
	t.player.set_process(false)
	t.sky.frozen=true
	t.player.model.hide()
	for layer in t.find_children("*","CanvasLayer",true,false):layer.hide()
	var d=t.dwellings
	d.resources[d.ROOM]=load(d.ROOM)
	var cam=t.player.camera
	var h=d.homes[13]
	var shots={
		"market":[Vector3(-1,2.1,14.5),Vector3(.1,2,10.7),14.],
		"bridge":[Vector3(-1,1.75,-20),Vector3(7,1.2,-23),23.],
		"falls":[Vector3(64.5,14.6,-48.75),Vector3(80,15,-57),14.],
		"room":[h.to_global(Vector3(0,1.65,1.2)),h.to_global(Vector3(-.7,1.1,h.depth-.4)),14.]}
	if "shaders" in args:
		shots={
			"ridge":[Vector3(76,25,-42),Vector3(90,29,-58),14.],
			"falls":[Vector3(65.7,14.6,-49.5),Vector3(80,15,-57),14.],
			"river":[Vector3(6,1.5,-16.5),Vector3(6,-.8,-23),14.],
			"fog":[Vector3(6,1.4,-27.8),Vector3(6,.3,-21),23.]}
	if "door" in args:
		h.set_open(true,true)
		h.set_window(true,true)
		shots={"door":[h.to_global(Vector3(h.entry,1.62,1.65)),h.to_global(Vector3(h.entry,1.52,-2.)),14.]}
	for id in shots:
		var v=shots[id]
		t.clock.hour=v[2]
		t.set_apparitions_night(t.clock.is_night())
		t.player.global_position=v[0]-Vector3.UP*1.45
		d.advance(t)
		cam.global_position=v[0]
		cam.look_at(v[1])
		cam.fov=72.
		cam.force_update_transform()
		cam.reset_physics_interpolation()
		t.sky.reset_phase()
		t.update_hillside_lighting()
		for i in 4:await physics_frame
		if "weather_check" in args:
			# Exercise the large fog offsets plus live ripples and rain.
			for bank in t.ambience_driver.banks:
				bank.phase=3500.
				bank.frozen=true
			var river=t.get_node("Valley").main_river
			river.ripple(Vector3(6.,0.,-19.))
			river._process(.48)
			river.set_rain(.86,7.5)
			for i in 3:RenderingServer.force_draw(false)
			if root.get_texture().get_image().save_png(folder.path_join(id+".png"))!=OK:
				quit(1)
				return
			continue
		var samples=[]
		for i in 7:
			var start=Time.get_ticks_usec()
			RenderingServer.force_draw(false)
			if i>=2:samples.append(Time.get_ticks_usec()-start)
		samples.sort()
		print("DRAW ",id," median_us ",samples[2]," calls ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," tris ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)," samples ",samples)
		if root.get_texture().get_image().save_png(folder.path_join(id+".png"))!=OK:
			quit(1)
			return
	t.queue_free()
	await process_frame
	OS.delay_msec(500)
	quit()
