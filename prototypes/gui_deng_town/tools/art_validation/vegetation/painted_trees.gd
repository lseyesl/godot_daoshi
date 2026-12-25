extends SceneTree
const Detail = preload("res://addons/procedural_trees/detailed_tree.gd")
var paint := preload("res://addons/procedural_trees/paint_profile.gd").new()
var camera := Camera3D.new()
var target: String
var current:Mesh

func _initialize(): call_deferred("run")

func shoot(id:String, center:Vector3, size:float, direction:Vector3):
	camera.size = size
	camera.position = center + direction.normalized()*22.
	camera.look_at(center)
	if OS.get_cmdline_user_args().has("wind"):
		if "-" in id: return
		for frame in 60:
			paint.wind(current,1.5,frame/20.)
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(target.path_join("%s-%03d.png"%[id,frame]))!=OK:
				quit(1)
				return
		return
	for j in 3: await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(target.path_join(id+".png")) != OK:
		push_error(id)
		quit(1)

func audit(id:String, mesh:Mesh):
	current = mesh
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].to_byte_array())
	print(id," ",mesh.get_faces().size()/3," ",ctx.finish().hex_encode())

func run():
	var styled := OS.get_cmdline_user_args().has("paint")
	if OS.get_cmdline_user_args().has("edges"): paint.edge_density = 1.
	target = OS.get_cmdline_user_args()[0]
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("bac4bd")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dce7f0")
	env.ambient_light_energy = .68
	camera.environment = env
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-42,149,0)
	sun.shadow_enabled = true
	sun.light_energy = 1.24
	sun.light_color = Color("fff1cf")
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(80,80)
	var soil := StandardMaterial3D.new()
	soil.albedo_color = Color("505958")
	ground.mesh.material = soil
	root.add_child(ground)
	for i in [0,2]:
		var sample := MeshInstance3D.new()
		root.add_child(sample)
		var builder = Detail.new()
		if OS.get_cmdline_user_args().has("guide"):
			if i==2: break
			builder.trunk_guide = Curve3D.new()
			builder.branch_guide = Curve3D.new()
			for v in [Vector3.ZERO,Vector3(1.,2.,0),Vector3(2.,3.,0),Vector3(1.7,5.,0)]:
				builder.trunk_guide.add_point(v)
			for v in [Vector3.ZERO,Vector3(-1,.6,0),Vector3(-3.,.7,.3)]:
				builder.branch_guide.add_point(v)
			builder.guide_mix = .85
		builder.tag_parts = styled
		sample.mesh = builder.build(i,460,212)
		var bounds := sample.mesh.get_aabb()
		if styled: sample.mesh = paint.finish(sample.mesh,i)
		sample.rotation.y = builder.facing-PI
		var id := "pine" if i==0 else "willow"
		audit(id,sample.mesh)
		bounds = sample.transform * bounds
		var center := bounds.get_center()
		await shoot(id,center,maxf(bounds.size.y,bounds.size.x)*1.09,Vector3(.13,.08,-1))
		await shoot(id+"-detail",Vector3(-.4 if i==2 else 0.,1.25,0),3.,Vector3(.13,.08,-1))
		var edge := Vector3(-1.65,4.8,0) if i==0 else Vector3(-3.1,3.3,0)
		await shoot(id+"-edge",edge,3.3,Vector3(.13,.08,-1))
		sample.free()
	if OS.get_cmdline_user_args().has("guide"):
		quit()
		return
	var walk = preload("res://scripts/lantern_walk.gd").new()
	walk.rng.seed = 1707
	walk.gateway()
	walk.batches.clear()
	walk.scholar_tree(styled)
	walk.finish()
	for node in walk.get_children():
		if node is MultiMeshInstance3D:
			walk.remove_child(node)
			node.position -= walk.TREE_BASE
			root.add_child(node)
			if node.multimesh.mesh is ArrayMesh:
				if styled: node.multimesh.mesh = paint.finish(node.multimesh.mesh,1)
				audit("locust",node.multimesh.mesh)
	walk.free()
	await shoot("locust",Vector3(-1,4.35,0),13.,Vector3(.1,.08,1))
	await shoot("locust-detail",Vector3(0,1.85,0),4.4,Vector3(.1,.08,1))
	await shoot("locust-edge",Vector3(2.2,6.25,0),4.2,Vector3(.1,.08,1))
	quit()
