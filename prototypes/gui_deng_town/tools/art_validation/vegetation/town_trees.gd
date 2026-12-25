extends SceneTree
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	var folder=args[0]
	var version=args[1]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var scene=load("res://scenes/main.tscn").instantiate()
	scene.painted_trees = version != "before"
	root.add_child(scene)
	for i in 6:await physics_frame
	scene.set_physics_process(false)
	var p=scene.player
	p.playback_enabled=false
	for layer in scene.find_children("*","CanvasLayer",true,false):layer.visible=false
	var sky=scene.sky
	sky.frozen=true
	sky.reset_phase()
	if "ambience_driver" in scene:
		scene.ambience_driver.elapsed=0.
		for bank in scene.ambience_driver.banks:
			bank.frozen=true
			bank.reset_phase()
	var rows={}
	p.hide()
	var views={
		"locust":[Vector3(.1,2.64,14.2),Vector3(-3.75,5.5,7.45)],
		"lane":[Vector3(-13,1.78,3),Vector3(-15.7,2.14,6.65)],
		"fan":[Vector3(-16,2.,-26),Vector3(-19.1,2.62,-27.7)],
		"gate":[Vector3(2.3,1.64,25.8),Vector3(-2.8,3.3,20.5)],
		"river":[Vector3(8.5,2.1,-22.6),Vector3(1,3.54,-31)],
		"crown":[Vector3(-5.3,2.32,2),Vector3(-3.75,5.9,7.45)],
		"trunk":[Vector3(-2.5,2.43,11.1),Vector3(-3.75,2.54,7.45)],
		"willow":[Vector3(6.4,1.9,-26.3),Vector3(1,3.3,-31)],
		"pass":[Vector3(-9.6,5.55,75),Vector3(-9,7.45,67)],
		"ridge":[Vector3(-5,11.5,80),Vector3(-20,9,71)],
		"roof":[Vector3(6,10,12),Vector3(-2,6,7)],
	}
	if version=="live":
		for unused in ["trunk","ridge","roof","willow"]:views.erase(unused)
	for key in views:
		p.position=views[key][0]-Vector3.UP*1.6
		for i in 110:p.update_camera()
		p.camera.global_position=views[key][0]
		p.camera.look_at(views[key][1])
		if scene.tree_lod:
			scene.tree_lod.update_view(p.camera.global_position)
			while scene.tree_lod.task>=0:
				await process_frame
			print(key," trees ",scene.tree_lod.entries.size()+scene.tree_lod.grove._trees.size()," baked ",scene.tree_lod.builds)
		for h in ([14.,0.] if key in ["locust","pass"] else [14.]):
			scene.clock.hour=h
			scene.set_apparitions_night(scene.clock.is_night())
			scene.update_hillside_lighting()
			for i in 3:await RenderingServer.frame_post_draw
			var id="%s-%s-%s"%[version,key,h]
			var image=root.get_texture().get_image()
			if image.save_png(folder+"/"+id+".png")!=OK:
				quit(1)
				return
			rows[id]=[str(p.camera.global_transform),sky.atmosphere.tonemap_exposure,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)]
			print(id)
	FileAccess.open(folder+"/"+version+"-town.json",FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	scene.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit()
