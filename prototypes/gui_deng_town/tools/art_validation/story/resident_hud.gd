extends SceneTree

func _initialize():call_deferred("run")

func run():
	var town=load("res://scenes/main.tscn").instantiate()
	town.capture_mouse=false
	root.add_child(town)
	var p=town.player
	var h=town.dwellings.homes[9]
	p.reset_at(h.to_global(Vector3(h.width*.5-1.38,.21,h.depth-1.56)))
	p.orbit_yaw=h.global_rotation.y+PI+.73
	p.model.rotation.y=h.global_rotation.y+.73
	p.orbit_pitch=-.12
	town.field_guide.intro=0.
	for hour in [14,22]:
		town.clock.hour=hour
		town.set_apparitions_night(hour==22)
		for i in 14:await physics_frame
		town.field_guide.remaining=0.
		if not town.request_interaction("home/9/trace"):
			push_error("Missed observation "+town.choose_target())
			quit(1)
			return
		for i in 5:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/reading-%s.png"%hour)!=OK:
			quit(1)
			return
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit()
