extends SceneTree
var town
var p
var folder
func _initialize():call_deferred("run")

func shoot(h,id,eye,focus,hour):
	town.clock.hour=hour
	town.set_apparitions_night(town.clock.is_night())
	town.update_hillside_lighting()
	p.global_position=h.to_global(Vector3(eye.x,.18,eye.z))
	town.dwellings.advance(town)
	p.camera.global_position=h.to_global(eye)
	p.camera.look_at(h.to_global(focus))
	p.camera.fov=72.
	for i in 3:await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder+"/"+id+".png")!=OK:
		quit(1)
	print(id)

func run():
	folder=OS.get_cmdline_user_args()[0]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	town=load("res://scenes/main.tscn").instantiate()
	town.capture_mouse=false
	root.add_child(town)
	for i in 6:await physics_frame
	p=town.player
	p.playback_enabled=false
	p.model.hide()
	town.sky.frozen=true
	town.sky.reset_phase()
	for layer in town.find_children("*","CanvasLayer",true,false):layer.visible=false
	var system=town.dwellings
	var h=system.homes[11]
	p.global_position=h.to_global(Vector3(.3,.23,-1.2))
	for i in 8:await physics_frame
	town.set_physics_process(false)
	var front=Vector3(.93,1.52,-2.13)
	var target=Vector3(.57,1.32,0)
	await shoot(h,"01-closed",front,target,14.)
	h.set_open(true,true)
	await shoot(h,"02-open",front,target,14.)
	await shoot(h,"03-room",Vector3(.96,1.69,.37),Vector3(-.6,1.26,3),14.)
	h.set_window(true,true)
	await shoot(h,"04-window",Vector3(.99,1.6,2.62),Vector3(-1.6,1.53,1.63),14.)
	await shoot(h,"05-night",Vector3(.96,1.69,.37),Vector3(-.6,1.26,3),23.)
	h.content.illuminate(false)
	await shoot(h,"06-dark",Vector3(.96,1.69,.37),Vector3(-.6,1.26,3),23.)
	h.content.illuminate(true)
	p.model.show()
	p.global_position=h.to_global(Vector3(h.entry,.18,1.15))
	p.orbit_yaw=h.global_rotation.y+PI-.4
	p.model.rotation.y=h.global_rotation.y
	p.orbit_pitch=-.1
	system.advance(town)
	for i in 60:p.update_camera()
	for i in 3:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+"/12-player.png")
	p.model.hide()
	h=system.homes[3]
	await shoot(h,"07-shop",Vector3(0,1.64,-2.68),Vector3(.12,1.5,0),21.)
	for memory in [false,true]:
		town.cycle=int(memory)
		var hour=13. if memory else 21.
		var eye=Vector3(0,1.63,.44)
		var aim=Vector3(0,1.43,3)
		h.set_open(false,true)
		if not memory:await shoot(h,"08-panel",eye,aim,hour)
		town.clock.hour=hour
		p.global_position=h.to_global(Vector3(0,.18,2))
		system.advance(town)
		if not town.request_interaction("home/3/screen"):
			push_error("Screen unavailable")
			quit(1)
			return
		h.content._process(1.)
		if not memory:await shoot(h,"09-opening",eye,aim,hour)
		await shoot(h,"11-memory" if memory else "10-hall",Vector3(0,1.66,5.12),Vector3(0,1.28,13),hour)
		system.leave(town)
		await physics_frame
	for lot in [20,36,43,46]:
		h=system.homes[lot]
		h.set_open(true,true)
		var distance=1.86 if lot==36 else h.approach_length+1.34
		await shoot(h,"house-%d"%lot,Vector3(h.entry,1.95-h.rise*.6,-distance),Vector3(h.entry,.8,0),14.)
		await shoot(h,"inside-%d"%lot,Vector3(h.entry,1.56,1.02),Vector3(-.76,1.37,3),14.)
	town.queue_free()
	await process_frame
	OS.delay_msec(400)
	quit()
