extends SceneTree
## Play the night sightings in the campaign. Optional output folder for render checks.
var failures := 0
var out := ""

func _initialize():
	call_deferred("run")

func check(ok: bool, label: String):
	if not ok:
		push_error(label)
		failures += 1

func capture(label: String):
	if out.is_empty():return
	for i in 2:await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join(label+".png")) == OK,label)

func run():
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		out = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(out)
	var town = load("res://scenes/systems/campaign.tscn").instantiate()
	town.capture_mouse = false
	root.add_child(town)
	for i in 8:await physics_frame
	town.set_physics_process(false)
	town.player.playback_enabled = false
	town.clock.hour = 21.
	town.set_apparitions_night(true)
	var cam = town.player.camera
	for id in ["FerryWorker", "PaperArtisan", "TempleKeeper"]:
		var ghost = town.actors.actor(id)
		var d = ghost.expression
		check(d != null and d.channels.size() == 24, id+" channels")
		if not d:continue
		for key in d.channels:
			check(d.set_channels({key: .7},0.) and absf(d.face.get_blend_shape_value(d.channels[key])-.7)<.001,id+" "+key)
		d.reset()
		d.blink()
		d.advance(.09)
		check(d.face.get_blend_shape_value(d.channels.eyes_closed_l)>.99,id+" blink")
		d.reset()
		var forward = ghost.figure.global_basis.z
		var eye: Vector3 = ghost.global_position + Vector3.UP * (1.47 if id=="PaperArtisan" else 1.55)
		town.player.reset_at(ghost.global_position + forward * 1.4)
		town.update_hillside_lighting()
		town.refresh_clock(0.)
		cam.global_position = eye + forward * 1.4
		cam.look_at(eye)
		ghost.advance(cam.global_position,cam,.95)
		check(ghost.started and d.active == ghost.arrival_pose and d.speech==0.,id+" arrival")
		print(id," ",d.active," ",ghost.manifestation)
		cam.fov = 38.
		cam.global_position = ghost.figure.global_position + forward * .96 + Vector3.UP * (eye.y-ghost.global_position.y)
		cam.look_at(ghost.figure.global_position + Vector3.UP * (eye.y-ghost.global_position.y-.04))
		await capture(id)
		ghost.advance(cam.global_position,cam,ghost.dwell-.55)
		check(d.active == ghost.departure_pose,id+" departure")
		ghost.advance(cam.global_position,cam,3.)
		check(ghost.seen and d.active=="neutral" and not ghost.figure.visible,id+" hidden")
		for i in 24:check(d.face.get_blend_shape_value(i)==0.,id+" reset")
		ghost.visual.switch_profile(preload("res://characters/innkeeper.tres"))
		check(not ghost.expression,id+" unbind")
	town.queue_free()
	for i in 6:await process_frame
	print("Spirit face failures ",failures)
	quit(failures)
