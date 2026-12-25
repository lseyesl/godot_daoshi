extends SceneTree
var folder: String
var actor
func _initialize(): call_deferred("run")

func shot(label:String):
	for i in 3:await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame.save_png(folder.path_join(label+".png"))!=OK:
		push_error(label)
		quit(1)

func run():
	folder = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	actor = preload("res://scripts/player.gd").new()
	actor.playback_enabled = false
	root.add_child(actor)
	var backdrop := WorldEnvironment.new()
	backdrop.environment = Environment.new()
	backdrop.environment.background_mode = Environment.BG_COLOR
	backdrop.environment.background_color = Color("394853")
	backdrop.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	backdrop.environment.ambient_light_color = Color("c2d4e5")
	backdrop.environment.ambient_light_energy = .66
	root.add_child(backdrop)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38,143,0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = BoxMesh.new()
	floor_mesh.mesh.size = Vector3(3,.12,2.)
	floor_mesh.position.y = -.06
	floor_mesh.material_override = StandardMaterial3D.new()
	floor_mesh.material_override.albedo_color = Color("56636b")
	root.add_child(floor_mesh)
	actor.model.rotation.y = .51
	actor.camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	actor.camera.size = 2.16
	actor.camera.position = Vector3(0,1.27,4.)
	actor.camera.look_at(Vector3.UP*.88)
	for clip in ["Walk","Run","Jump"]:
		actor.animation.play(clip)
		actor.animation.seek(actor.animation.current_animation_length*.31,true)
		actor.animation.pause()
		await shot(clip)
	if actor.has_method("switch_profile"):
		for id in ["ferry_worker","paper_artisan","innkeeper","temple_keeper","shen_zhao"]:
			if not actor.switch_profile(load("res://characters/"+id+".tres")):
				push_error(str(actor.model.report))
				quit(1)
				return
			actor.animation.play("Walk")
			actor.animation.seek(actor.animation.current_animation_length*.31,true)
			actor.animation.pause()
			await shot(id)
	quit()
