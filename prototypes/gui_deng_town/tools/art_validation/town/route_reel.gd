extends SceneTree
## Sample two continuous camera moves at 12 fps. Set --fixed-fps 12.
func _initialize(): run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	if args.is_empty():
		quit(1)
		return
	var folder=args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var town=load("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 6:await physics_frame
	var p=town.player
	for layer in town.find_children("*","CanvasLayer",true,false):layer.visible=false
	town.set_physics_process(false)
	town.clock.hour=19.02
	town.set_apparitions_night(true)
	for shot in 2:
		p.playback_enabled=false
		p.reset_at(Vector3(-9.27,-.079,-10.395) if not shot else Vector3(2.25,.1,25.))
		p.orbit_yaw=1.29 if not shot else 0.
		p.orbit_pitch=-.16
		p.model.rotation.y=p.orbit_yaw+PI
		for i in 70:p.update_camera()
		if shot:
			p.playback_enabled=true
			Input.action_press("move_forward")
		for i in 36:
			if not shot:
				p.orbit_yaw=lerpf(1.29,-1.054,smoothstep(3.,29.,i))
				for tick in 5:p.update_camera()
			town.ambience_driver.advance(1./12.,0.)
			town.update_hillside_lighting()
			await RenderingServer.frame_post_draw
			var file=folder.path_join("%03d.png"%(shot*36+i))
			if root.get_texture().get_image().save_png(file)!=OK:
				quit(1)
				return
		print("End ",shot," ",p.position)
	Input.action_release("move_forward")
	quit()
