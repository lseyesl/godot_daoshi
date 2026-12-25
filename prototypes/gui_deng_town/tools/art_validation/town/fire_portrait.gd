extends SceneTree
## Fixed camera material inspection only. No story or save.
func _initialize():call_deferred("run")
func run():
	var out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var world=Node3D.new()
	root.add_child(world)
	var model=preload("res://addons/character_system/visual.gd").new()
	model.profile=preload("res://characters/shen_zhao.tres")
	world.add_child(model)
	var look=preload("res://scripts/runtime/fire_appearance.gd").new()
	look.bind(model)
	var sun=DirectionalLight3D.new()
	world.add_child(sun)
	sun.rotation_degrees=Vector3(-35,32,0)
	var cam=Camera3D.new()
	world.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=.77
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color("343d43")
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("e2ecff")
	cam.environment.ambient_light_energy=.54
	for angle in [0,145]:
		cam.position=Vector3(0,1.59,2).rotated(Vector3.UP,deg_to_rad(angle))
		cam.look_at(Vector3(0,1.59,0))
		for count in [3,2,1,0]:
			look.advance(count,3.)
			for j in 3:
				await process_frame
				RenderingServer.force_draw(false)
			assert(root.get_texture().get_image().save_png(out+"/%d-%d.png"%[angle,count])==OK)
	world.free()
	quit()
