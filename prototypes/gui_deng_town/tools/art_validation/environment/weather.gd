extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var args = OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(1)
		return
	var folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	var scene = preload("res://examples/architecture/inn_walk.tscn").instantiate()
	scene.capture_mouse = false
	root.add_child(scene)
	var player = scene.get_node("Player")
	player.playback_enabled = false
	player.hide()
	var weather = scene.get_node("Weather")
	weather.set_process(false)
	weather.sound_enabled = false
	var cam = scene.get_node("Sample/Camera")
	cam.make_current()
	cam.position = Vector3(1.9,1.38,12.5)
	cam.look_at(Vector3(-0.2,1.65,4.8))
	cam.fov = 64
	for i in 6:
		await physics_frame
	weather.target_rain = 0.
	weather.advance(50.)
	if args.has("movie"):
		weather.transition_seconds = 2.
		weather.soak_seconds = 4.
		weather.dry_seconds = 4.
		for i in 96:
			weather.target_rain = 1. if i>=6 and i<48 else 0.
			weather.advance(0.125)
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(folder.path_join("%03d.png"%i)) != OK:
				quit(1)
				return
	else:
		for shot in [["clear",0.,1.],["drizzle",0.35,2.],["storm",1.,14.],
				["stopped",0.,4.],["dry",0.,40.],["canal",1.,15.],["inside",1.,1.]]:
			if shot[0]=="canal":
				cam.position = Vector3(-6.55,1.44,10.7)
				cam.look_at(Vector3(-8.25,0,7.9))
			elif shot[0]=="inside":
				cam.position = Vector3(0,1.58,1.2)
				cam.look_at(Vector3(0,1.28,6.5))
			weather.target_rain = shot[1]
			for i in roundi(shot[2]*20):
				weather.advance(0.05)
			for i in 3:
				await RenderingServer.frame_post_draw
			print(shot[0]," rain ",weather.intensity," moisture ",weather.surface_water," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			if root.get_texture().get_image().save_png(folder.path_join(shot[0]+".png")) != OK:
				quit(1)
				return
	quit()
