extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(args[0])
	var scene = preload("res://examples/environment/waterfall/waterfall.tscn").instantiate()
	root.add_child(scene)
	var weather = scene.get_node("Weather")
	var falls = scene.get_node("Falls")
	weather.set_process(false)
	for i in 5:
		await process_frame
	print("Rock impacts ",falls.impacts)
	if falls.impacts.is_empty():
		quit(1)
		return
	var movie := args.has("movie")
	for i in (96 if movie else 4):
		var label := "%03d"%i if movie else str(["clear","drizzle","storm","ledge"][i])
		if label == "ledge":
			scene.close_view = true
			scene._view()
		weather.target_rain = (1. if i>=8 and i<56 else 0.) if movie else [0.,.35,1.,0.][i]
		weather.advance(.125 if movie else 3.)
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(args[0].path_join(label+".png")) != OK:
			quit(1)
			return
		if not movie:
			print(label, " flow ",falls.flow)
	quit()
