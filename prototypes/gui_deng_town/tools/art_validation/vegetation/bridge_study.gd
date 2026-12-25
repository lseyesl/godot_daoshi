extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var args := OS.get_cmdline_user_args()
	var prefix := args[0].path_join(args[1])
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var scene = preload("res://scenes/previews/bridge_study.tscn").instantiate()
	scene.stylized = args[1] != "baseline"
	root.add_child(scene)
	var rows := []
	for i in range(3 + scene.VIEWS.size() - 1):
		scene.set_view(maxi(0,i-2))
		scene.set_time(i if i < 3 else 0)
		var lod = scene.town.tree_lod
		while lod.task >= 0:
			OS.delay_usec(200)
			lod.update_view(scene.camera.position)
		for j in 2: await RenderingServer.frame_post_draw
		var samples := []
		if i < 3 and args.size() == 2:
			for j in 5:
				var start := Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
				samples.append((Time.get_ticks_usec()-start)*.001)
		var row := {
			"view":scene.view,"hour":scene.town.clock.hour,"ms":samples,
			"calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			"texture_bytes":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)}
		print(row)
		rows.append(row)
		root.get_texture().get_image().save_png(prefix+str(i)+".png")
	FileAccess.open(prefix+".json",FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	scene.queue_free()
	await process_frame
	quit()
