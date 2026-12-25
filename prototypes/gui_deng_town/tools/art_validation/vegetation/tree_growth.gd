extends SceneTree
const Wind = preload("res://addons/vegetation_wind/wind.gd")
var folder: String
var scene
func _initialize():
	call_deferred("run")

func shot(name:String):
	for i in 3:await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(folder.path_join(name+".png"))!=OK:
		push_error(name)
		quit(1)
	print(name," ",scene.plant.stats)

func run():
	folder = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	for id in ["courtyard","bank","cliff","avenue"]:
		scene = load("res://examples/vegetation/tree_"+id+".tscn").instantiate()
		root.add_child(scene)
		for i in 3:await physics_frame
		scene.configure(false)
		for i in 2:await physics_frame
		await shot(id+"-off")
		scene.configure(true)
		for i in 2:await physics_frame
		await shot(id+"-on")
		scene.plant.debug_growth = true
		await shot(id+"-debug")
		scene.plant.debug_growth = false
		scene.plant.material_override = Wind.new().material("willow" if id=="bank" else "pine")
		await shot(id+"-wind1")
		for i in 8:await process_frame
		await shot(id+"-wind2")
		scene.plant.material_override = null
		scene.camera.size = 2.35
		scene.camera.position = Vector3(-1.,1.05,1.55) if id=="bank" else Vector3(2.,2.6,4.)
		scene.camera.look_at(Vector3(0,.24,0))
		await shot(id+"-roots")
		# Choose an exposed foreground pad from the final, retained geometry.
		var focus := Vector3(0,3.15,0)
		if id!="courtyard":
			var best := -INF
			for p: Vector3 in scene.plant.result.centres:
				var score := p.z+.3*p.x-.25*absf(p.y-3.6)
				if score>best:
					focus = p
					best = score
		scene.camera.size = 3.25
		scene.camera.position = focus+Vector3(2.,1.,5.)
		scene.camera.look_at(focus)
		await shot(id+"-detail")
		scene.wide()
		for index in [1,2]:
			scene.variant(index)
			for i in 3:await physics_frame
			await shot(id+"-step"+str(index))
		scene.free()
		await process_frame
	quit()
