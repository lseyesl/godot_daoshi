extends SceneTree
## Compare the authored spawn and shoulder camera with the same clock.
func _initialize():run.call_deferred()

func run():
	var args=OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled=false
	var t=load("res://scenes/main.tscn").instantiate()
	t.capture_mouse=false
	root.add_child(t)
	for i in 12:await physics_frame
	t.set_physics_process(false)
	var p=t.player
	p.playback_enabled=false
	p.set_physics_process(false)
	t.clock.hour=14.
	t.set_apparitions_night(false)
	t.update_hillside_lighting()
	if p.xr:
		assert(not p.model.visible and p.xr.simulated)
	else:
		for i in 90:p.update_camera()
		var d=p.model.skin.get_node_or_null("Detail")
		if d:
			while not d.pending.is_empty():await process_frame
			for i in 2:await process_frame
			assert(d.level==0)
	for i in 3:
		await process_frame
		RenderingServer.force_draw()
	var label="vr" if p.xr else "town"
	print(label," ",p.camera.global_transform," ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	assert(root.get_texture().get_image().save_png(args[0].path_join(label+".png"))==OK)
	t.queue_free()
	for i in 5:await process_frame
	quit()
