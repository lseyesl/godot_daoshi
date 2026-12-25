extends SceneTree
## Run with a real rendering driver. At fixed light and camera, only the
## moving version should produce different pixels at the two wind phases.
func _initialize():
	call_deferred("run")

func run():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10.
	camera.position = Vector3(1.,3.9,12.)
	root.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-43,-31,0)
	root.add_child(sun)
	var specimen := MeshInstance3D.new()
	root.add_child(specimen)
	for kind in [0,2]:
		var levels = preload("res://scripts/bridge_study/trees/library.gd").levels(kind)
		for level in 4:
			specimen.mesh = levels[level]
			var paint = specimen.mesh.surface_get_material(0).duplicate()
			specimen.material_override = paint
			for wind in [0.,.8]:
				paint.set_shader_parameter("wind_strength",wind)
				var frames := []
				for phase in [.5,1.6]:
					paint.set_shader_parameter("wind_clock",phase)
					for i in 2: await RenderingServer.frame_post_draw
					frames.append(root.get_texture().get_image().get_data())
				if frames[0].is_empty() or (frames[0]!=frames[1])!=(wind>0.):
					push_error("Wind mismatch %d LOD%d strength %.1f"%[kind,level,wind])
					quit(1)
					return
			print("PASS wind ",kind," LOD",level)
	quit()
