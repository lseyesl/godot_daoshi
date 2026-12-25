extends SceneTree
func _initialize():call_deferred("run")
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var t=preload("res://scenes/main.tscn").instantiate()
	root.add_child(t)
	var p=t.player
	t.set_physics_process(false)
	p.hide()
	t.tree_lod.set_process(false)
	for layer in t.find_children("*","CanvasLayer",true,false):layer.visible=false
	t.clock.hour=14.
	t.sky.frozen=true
	t.sky.reset_phase()
	for pair in [[Vector3(-9.6,5.55,75),Vector3(-9,7.45,67)],[Vector3(2.3,1.64,25.8),Vector3(-2.8,3.3,20.5)],[Vector3(8.5,2.1,-22.6),Vector3(1,3.54,-31)]]:
		p.position=pair[0]-Vector3.UP*1.6
		for i in 110:p.update_camera()
		p.camera.global_position=pair[0]
		p.camera.look_at(pair[1])
		t.tree_lod.update_view(pair[0])
		while t.tree_lod.task>=0:
			OS.delay_usec(100)
			t.tree_lod.update_view(pair[0])
		for i in 4:await RenderingServer.frame_post_draw
		var times=[]
		for i in 7:
			var tick=Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			times.append((Time.get_ticks_usec()-tick)*.001)
		times.sort()
		print(pair[0]," median ",times[3]," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," times ",times)
	t.queue_free()
	await process_frame
	quit()
