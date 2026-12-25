extends SceneTree
func _initialize():call_deferred("run")
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var world=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("9ba7aa")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("edeefe")
	env.ambient_light_energy=.65
	world.environment=env
	root.add_child(world)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-42,149,0)
	sun.shadow_enabled=true
	sun.light_energy=1.18
	root.add_child(sun)
	var args=OS.get_cmdline_user_args()
	var camera=Camera3D.new()
	root.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=10.8
	camera.position=Vector3(1.8,4.28,-11)
	camera.look_at(Vector3(0,3.57,0))
	var sample=MeshInstance3D.new()
	root.add_child(sample)
	var floor_mesh=MeshInstance3D.new()
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.mesh.size=Vector2(60,60)
	var soil=StandardMaterial3D.new()
	soil.albedo_color=Color("848982")
	floor_mesh.mesh.material=soil
	root.add_child(floor_mesh)
	for style in ["tree_generator","detailed_tree"]:
		var generator=load("res://addons/procedural_trees/"+style+".gd")
		for i in 5:
			var builder=generator.new()
			sample.mesh=builder.build(i%4,460,212,i==4)
			print(style," ",i," triangles ",sample.mesh.get_faces().size()/3)
			for j in 3:await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(args[0]+"/"+style+str(i)+".png")!=OK:
				quit(1)
				return
			if style=="detailed_tree" and i<4:
				sample.rotation.y=builder.facing-PI
				var shift=Vector3.LEFT*(1.1 if i==2 else 0.)
				camera.position+=shift
				for j in 3: await RenderingServer.frame_post_draw
				if root.get_texture().get_image().save_png(args[0]+"/front"+str(i)+".png")!=OK:
					quit(1)
					return
				camera.position-=shift
				sample.rotation.y=0.
	sample.hide()
	# Replay the entry sequence off-tree to preserve the landmark's random state.
	var walk=preload("res://scripts/lantern_walk.gd").new()
	walk.rng.seed=1707
	walk.gateway()
	walk.batches.clear()
	walk.scholar_tree()
	walk.finish()
	for node in walk.get_children():
		if node is MultiMeshInstance3D:
			walk.remove_child(node)
			node.position-=walk.TREE_BASE
			root.add_child(node)
	walk.free()
	camera.size=18.
	camera.position=Vector3(1.8,5.5,18)
	camera.look_at(Vector3(0,4,0))
	for j in 3: await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(args[0]+"/front4.png")!=OK:
		quit(1)
		return
	quit()
