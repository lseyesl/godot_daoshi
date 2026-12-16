extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var scene = preload("res://examples/architecture/abandoned_inn.tscn").instantiate()
	root.add_child(scene)
	var field = scene.get_node("Influence")
	var cam = scene.get_node("Camera")
	var folder = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	await field.baked
	for mode in ["wetness","growth","contact","exposure","pools"]:
		field.view = ["","wetness","growth","contact","exposure","pools"].find(mode)
		cam.position = Vector3(0,17,10)
		cam.look_at(Vector3(0,0,8))
		cam.fov = 65
		if not await save_shot(folder,mode):
			return
	field.view = 0
	for stage in ["dry","rain"]:
		field.rain = 0.0 if stage == "dry" else 0.88
		await field.baked
		cam.position = Vector3(1.9,1.25,12.5)
		cam.look_at(Vector3(-0.2,0.75,5.0))
		cam.fov = 64
		if not await save_shot(folder,stage):
			return
	quit()

func save_shot(folder: String, id: String) -> bool:
	for frame in 3:
		await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(id+".png")) != OK:
		quit(1)
		return false
	print(id)
	return true
