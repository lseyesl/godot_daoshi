extends "masters.gd"
## Capture tree-only costs, with the same camera, renderer and light.
## Run timing and wind capture separately to avoid readback in the timing loop.
func run():
	if "--prepare" in OS.get_cmdline_user_args():
		var generator=load("res://scripts/world/masters/specimen.gd")
		var held=[]
		var t=Time.get_ticks_usec()
		for k in 4:
			for level in 4:held.append(generator.make(k,level))
		var built=Time.get_ticks_usec()
		for k in 4:Catalog.load_levels(k)
		var read=Time.get_ticks_usec()
		print("16 meshes, build ms ",(built-t)*.001," read ms ",(read-built)*.001)
		quit()
		return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	camera=Camera3D.new()
	root.add_child(camera)
	camera.position=Vector3(0,2.,13.5)
	camera.fov=58
	camera.look_at(Vector3(0,3.3,0))
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("cad2c9")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy=.68
	camera.environment=env
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-43,-31,0)
	root.add_child(sun)
	var grove=Catalog.new()
	root.add_child(grove)
	var args=OS.get_cmdline_user_args()
	var kinds=[0,2,3,1]
	var start=Time.get_ticks_usec()
	for k in kinds:Catalog.load_levels(k)
	print("Read 16 baked meshes, ms ",(Time.get_ticks_usec()-start)/1000.)
	for i in 4:
		grove.plant(kinds[i],Transform3D(Basis.IDENTITY,Vector3(-9.6+6.2*i,0,0)))
	grove.update_view(camera.position)
	if not args.is_empty():
		var willow=grove.get_child(1)
		for tree in grove.get_children():tree.visible=tree==willow
		camera.position=willow.position+Vector3(1.1,1.9,6.8)
		camera.look_at(willow.position+Vector3(.94,3.14,0))
		grove.update_view(camera.position)
		grove.strength(1.15)
		var mat=willow.get_active_material(0)
		for i in 96:
			mat.set_shader_parameter("wind_clock",i/24.)
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(args[0]+"/wind%03d.png"%i)!=OK:
				quit(1)
				return
		quit()
		return
	var previous=Node3D.new()
	root.add_child(previous)
	for i in 4:
		var tree=MeshInstance3D.new()
		tree.position=grove.get_child(i).position
		previous.add_child(tree)
		tree.mesh=baseline(kinds[i])
		if tree.mesh.get_surface_count()>1:
			var body=ArrayMesh.new()
			body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,tree.mesh.surface_get_arrays(0))
			body.surface_set_material(0,tree.mesh.surface_get_material(0))
			tree.mesh=body
	for group in [previous,grove]:
		var total=0
		for tree in group.get_children():
			total+=maxi(tree.mesh.surface_get_array_index_len(0),tree.mesh.surface_get_array_len(0))/3
		print("Mid triangles ",total)
	var samples=[[],[]]
	for which in [0,1,1,0]:
		previous.visible=which==0
		grove.visible=which==1
		for i in 6:await RenderingServer.frame_post_draw
		var tick=Time.get_ticks_usec()
		for i in 20:
			await RenderingServer.frame_post_draw
			var now=Time.get_ticks_usec()
			samples[which].append((now-tick)/1000.)
			tick=now
		print("draws ",which," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	for i in 2:
		samples[i].sort()
		print(["old","new"][i]," median ms ",(samples[i][19]+samples[i][20])*.5," p95 ",samples[i][37])
	quit()
