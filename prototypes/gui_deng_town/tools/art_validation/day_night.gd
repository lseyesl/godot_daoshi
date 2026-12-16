extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(args[0])
	var scene = preload("res://examples/environment/day_night/day_night.tscn").instantiate()
	root.add_child(scene)
	var sky = scene.get_node("Sky")
	var weather = scene.get_node("Weather")
	sky.autonomous = false
	scene.readout.hide()
	sky.frozen=true
	sky.reset_phase()
	weather.set_process(false)
	for i in 6:
		await process_frame
	var movie := args.has("movie")
	var views := ["dawn","sun","storm","dusk","moon","night"]
	for i in (144 if movie else views.size()):
		var label := "%03d"%i if movie else str(views[i])
		sky.hour = 5.+i/6. if movie else [6.55,10.,10.,17.48,22.,0.][i]
		weather.target_rain = float(i>=40 and i<57) if movie else float(i==2)
		weather.transition_seconds = 1.2
		if movie:sky.advance_phase(.125)
		weather.advance(.125 if movie else 3.)
		sky.apply_at(sky.hour)
		if i==2 and not movie and sky.atmosphere.fog_density < .018+sky.storm_fog-.0001:
			push_error("Rain did not reach the sky")
			quit(1)
			return
		scene._process(0.)
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(args[0].path_join(label+".png")) != OK:
			quit(1)
			return
	quit()
