extends SceneTree
func _initialize():call_deferred("run")
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var world=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("373f44")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("edeefe")
	env.ambient_light_energy=.52
	world.environment=env
	root.add_child(world)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-42,149,0)
	sun.shadow_enabled=true
	sun.light_energy=1.36
	root.add_child(sun)
	var camera=Camera3D.new()
	root.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=4.9
	camera.position=Vector3(6,5.6,-9)
	camera.look_at(Vector3(0,.88,0))
	var sample=MeshInstance3D.new()
	root.add_child(sample)
	var folder=OS.get_cmdline_user_args()[0]
	var roof=preload("res://scenes/parts/joinery/street_roof.gd")
	for kind in roof.Form:
		sample.mesh=roof.build(5.25,4.14,1,21,roof.Form[kind])
		for i in 3:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(folder+"/"+kind+".png")!=OK:
			quit(1)
			return
	quit()
