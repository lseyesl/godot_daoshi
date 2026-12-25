extends SceneTree
## Complement render_bench.gd with fill-heavy views, independent of town AI.
## godot --disable-render-loop --fixed-fps 60 --script tools/art_validation/town/shader_study.gd -- "${TMPDIR:-$PWD}"/shots
func _initialize():
	run.call_deferred()

func study(key:String)->Node3D:
	if key=="fog":
		return load("res://addons/local_fog/demo/local_fog.tscn").instantiate()
	var scene=Node3D.new()
	var cam=Camera3D.new()
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-45,-35,0)
	scene.add_child(cam)
	scene.add_child(sun)
	match key:
		"ridge":
			scene.add_child(load("res://terrain/foothills.tscn").instantiate())
			cam.position=Vector3(76,25,-42)
			cam.look_at_from_position(cam.position,Vector3(90,29,-58))
		"river":
			var river=load("res://addons/river_water/river.gd").new()
			scene.add_child(river)
			for floor_plate in [true,false]:
				var box=MeshInstance3D.new()
				box.mesh=BoxMesh.new()
				box.scale=Vector3(12,.3,15) if floor_plate else Vector3(.5,2.,.5)
				box.position=Vector3(0,-1.,0) if floor_plate else Vector3(-.8,0.,1.)
				scene.add_child(box)
			cam.position=Vector3(0,1,5)
			cam.rotation_degrees.x=-28
		"falls":
			var waterfall=load("res://addons/procedural_waterfall/waterfall.gd").new()
			scene.add_child(waterfall)
			cam.position=Vector3(0,-4.,8.)
			cam.fov=74
	return scene

func run():
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(args[0])
	for key in ["ridge","falls","river","fog"]:
		var scene=study(key)
		root.add_child(scene)
		for i in 8:await physics_frame
		var samples=[]
		for i in 20:
			var start=Time.get_ticks_usec()
			RenderingServer.force_draw(false)
			if i>=3:samples.append(Time.get_ticks_usec()-start)
		samples.sort()
		print("DRAW ",key," median_us ",samples[8]," samples ",samples)
		if root.get_texture().get_image().save_png(args[0].path_join(key+".png"))!=OK:
			quit(1)
			return
		scene.queue_free()
		await process_frame
	quit()
