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
	var shots={
		"overview":[Vector3(-17,11,-61),Vector3(-6,-1,-74),14.],
		"market":[Vector3(-9.3,1.73,-36.5),Vector3(-9.6,1.25,-43),14.],
		"entrance":[Vector3(-9,1.8,-47),Vector3(-12,1,-60),14.],
		"landing":[Vector3(-13,1.73,-59.6),Vector3(-10,.22,-71),14.],
		"night":[Vector3(-13,1.73,-59.6),Vector3(-10,.22,-71),23.],
		"shore":[Vector3(-7.8,1.73,-59.15),Vector3(-13,.5,-67),18.],
		"island":[Vector3(-13,1.66,-70),Vector3(-5,3.,-85),14.]}
	for id in shots:
		var v=shots[id]
		t.clock.hour=v[2]
		t.set_apparitions_night(t.clock.is_night())
		t.player.global_position=v[0]-Vector3.UP*1.45
		d.advance(t)
		cam.global_position=v[0]
		cam.look_at(v[1])
		cam.fov=62.
		cam.force_update_transform()
		cam.reset_physics_interpolation()
		t.sky.reset_phase()
		t.update_hillside_lighting()
		for i in 4:await physics_frame
		for i in 3:RenderingServer.force_draw(false)
		print(id," ",cam.global_position)
		if root.get_texture().get_image().save_png(folder.path_join(id+".png"))!=OK:
			quit(1)
			return
	t.queue_free()
	await process_frame
	OS.delay_msec(500)
	quit()
