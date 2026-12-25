extends SceneTree
## Fixed framing across all levels. The baseline uses the existing town recipe.
const Catalog=preload("res://scripts/world/masters/catalog.gd")
const Old=preload("res://scripts/world/town_trees.gd")
var camera:Camera3D
var sample:MeshInstance3D
var folder:String

func _initialize():call_deferred("run")

func baseline(kind:int):
	var raw:Mesh
	if kind==1:
		var walk=preload("res://scripts/world/lantern_walk.gd").new()
		walk.rng.seed=1707
		walk.scholar_tree(true)
		for group in walk.batches.values():
			if group[0].has_meta("landmark_tree"):raw=group[0]
		walk.free()
	else:
		raw=Old.build(kind,831+kind,0)
	return Old.profile().finish(raw,kind)

func run():
	folder=OS.get_cmdline_user_args()[0]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var world=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("cad2c9")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("edf2fd")
	env.ambient_light_energy=.66
	world.environment=env
	root.add_child(world)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-43,-31,0)
	sun.light_energy=1.08
	root.add_child(sun)
	camera=Camera3D.new()
	root.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	sample=MeshInstance3D.new()
	root.add_child(sample)
	for k in [0,2,3,1]:
		camera.size=10.8 if k==1 else 8.55
		camera.position=Vector3(1.2,3.4,12)
		camera.look_at(Vector3(.7 if k==2 else 0.,3.72 if k==1 else 3.15,0))
		var levels=Catalog.load_levels(k)
		for l in [0,1,2,3,-1]:
			sample.mesh=levels[l] if l>=0 else baseline(k)
			for s in sample.mesh.get_surface_count():
				var mat=sample.mesh.surface_get_material(s)
				if mat is ShaderMaterial:mat.set_shader_parameter("wind_clock",.5)
			await shot("%s_%d"%[Catalog.NAMES[k],l])
		sample.mesh=levels[0]
		camera.position=Vector3(-8.,1.64,5.)
		camera.look_at(Vector3(0,3.5,0))
		await shot(Catalog.NAMES[k]+"_side")
	quit()

func shot(id:String):
	for i in 2:await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder+"/"+id+".png")!=OK:quit(1)
