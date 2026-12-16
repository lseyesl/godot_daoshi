extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var scene = preload("res://examples/architecture/abandoned_inn.tscn").instantiate()
	root.add_child(scene)
	var cam = scene.get_node("Camera")
	var roof = scene.get_node("Inn/Roof")
	var folder = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	for i in 10:
		if i < 5:
			roof.form = i
			cam.position = Vector3(12,11,16)
			cam.look_at(Vector3(0,4,0))
		elif i == 5:
			roof.form = 2
			cam.position = Vector3(6,3.2,18)
			cam.look_at(Vector3(0,4.05,1))
		elif i == 6:
			cam.position = Vector3(0,1.6,3.5)
			cam.look_at(Vector3(3,1.6,0))
			cam.fov = 68
		elif i == 7:
			cam.position = Vector3(1,1.6,9)
			cam.look_at(Vector3(-0.5,2.55,4))
		elif i == 8:
			cam.position = Vector3(8,3.6,15)
			cam.look_at(Vector3(0,3.6,1))
			cam.fov = 44
			scene.get_node("Sun").light_energy = 0.13
			scene.get_node("Atmosphere").environment.ambient_light_energy = 0.21
		else:
			var player = preload("res://scripts/player.gd").new()
			scene.add_child(player)
			player.reset_at(Vector3(0,0.05,9))
			for tick in 12:
				await physics_frame
		for frame in 3:
			await RenderingServer.frame_post_draw
		print(i," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		root.get_texture().get_image().save_png(folder.path_join(str(i)+".png"))
	quit()
