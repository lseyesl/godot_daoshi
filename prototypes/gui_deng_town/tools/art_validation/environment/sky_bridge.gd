extends SceneTree
func _initialize():call_deferred("run")
func run():
	var folder=OS.get_cmdline_user_args()[0]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var scene=load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	for i in 6:await physics_frame
	scene.process_mode=Node.PROCESS_MODE_DISABLED
	for layer in scene.find_children("*","CanvasLayer",true,false):layer.visible=false
	var sky=scene.sky
	sky.frozen=true
	sky.reset_phase()
	scene.player.position=Vector3(-1,0,-20)
	scene.player.hide()
	var cam=scene.player.camera
	cam.global_position=Vector3(-1.1,1.72,-20.)
	cam.look_at(Vector3(6,5.9,-25.5))
	scene.clock.hour=17.5
	for mode in ["compat","standard","hybrid"]:
		sky.quality=0 if mode=="compat" else 2
		if mode=="hybrid":preload("res://examples/environment/day_night/sky_maps/setup.gd").install(sky)
		scene.update_hillside_lighting()
		for i in 4:await RenderingServer.frame_post_draw
		print(mode," ",cam.global_transform," ",sky.atmosphere.tonemap_exposure)
		if root.get_texture().get_image().save_png(folder+"/ridge-"+mode+".png")!=OK:
			quit(1)
			return
	quit()
