extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var scene = preload("res://examples/architecture/abandoned_inn.tscn").instantiate()
	root.add_child(scene)
	var cam = scene.get_node("Camera")
	var folder = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	for i in 6:
		await physics_frame
	for shot in [
			["junction",Vector3(0,17,10),Vector3(0,0,8),65],
			["stairs",Vector3(2.9,1.25,8.4),Vector3(8,0.9,9.8),59],
			["canal",Vector3(-6.8,3.4,14),Vector3(-5,0.8,6),63],
			["front",Vector3(6,3.2,18),Vector3(0,4.05,1),38],
			["threshold",Vector3(1,1.6,9),Vector3(-0.5,2.55,4),68],
			["night",Vector3(8,3.6,15),Vector3(0,3.6,1),44]]:
		cam.position = shot[1]
		cam.look_at(shot[2])
		cam.fov = shot[3]
		if shot[0]=="night":
			scene.get_node("Sun").light_energy = 0.13
			scene.get_node("Atmosphere").environment.ambient_light_energy = 0.21
		for j in 3:
			await RenderingServer.frame_post_draw
		print(shot[0]," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if root.get_texture().get_image().save_png(folder.path_join(shot[0]+".png")) != OK:
			quit(1)
			return
	quit()
