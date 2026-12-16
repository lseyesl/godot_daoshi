extends SceneTree
const Report=preload("res://addons/art_validation/report.gd")
const Court=preload("res://examples/materials/material_courtyard.tscn")
var folder:String
var t
var stats:={}
var failed:=false

func _initialize():call_deferred("run")

func frames(n:=3):
	for i in n:await RenderingServer.frame_post_draw

func shot(id:String):
	await frames()
	var image=root.get_texture().get_image()
	if not Report.valid(image,[1600,1000]) or image.save_png(folder.path_join(id+".png"))!=OK:
		push_error("Invalid capture "+id)
		failed=true
	print("SHOT ",id)
	return image

func count(node,materials:Dictionary):
	var mesh:Mesh
	if node is MeshInstance3D:mesh=node.mesh
	if node is MultiMeshInstance3D and node.multimesh:mesh=node.multimesh.mesh
	if mesh:
		for i in mesh.get_surface_count():
			var mat=node.get_active_material(i) if node is MeshInstance3D else mesh.surface_get_material(i)
			if mat:materials[mat.get_instance_id()]=true
	for child in node.get_children(true):count(child,materials)

func measure():
	var mats:={}
	count(t,mats)
	return {"draw":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"triangles":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"texture_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		"active_materials":mats.size(),"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)}

func bench(label:String):
	await frames(5)
	var row=measure()
	var timings:=[]
	for i in 20:
		var start:=Time.get_ticks_usec()
		for zone in t.zones:
			zone.get_node("House").rebuild()
			zone.get_node("House/Roof").rebuild()
			zone.get_node("Drive").rebuild()
		timings.append((Time.get_ticks_usec()-start)/1000.)
		await process_frame
	timings.sort()
	row.median_rebuild_ms=(timings[9]+timings[10])*.5
	await frames(5)
	row.after_20=measure()
	await frames(12)
	row.steady=measure()
	stats[label]=row
	print("BENCH ",label," ",row)

func run():
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	stats.adapter=RenderingServer.get_video_adapter_name()
	stats.renderer=RenderingServer.get_current_rendering_method()
	for before in [true,false]:
		t=Court.instantiate()
		t.baseline=before
		root.add_child(t)
		t.get_node("West/Weather").set_process(false)
		await bench("before" if before else "library")
		if before:
			await shot("00-before")
			t.free()
			await frames()
	var dry=await shot("01-default")
	var camera=t.get_node("View")
	var view=camera.global_transform
	camera.global_position=Vector3(-2.5,1.8,4.7)
	camera.look_at(Vector3(-3.2,1.62,.0))
	await shot("timber")
	camera.global_transform=view
	t.decorate(t.get_node("West"),true)
	await shot("02-aged")
	camera.global_position=Vector3(-2.5,1.8,4.7)
	camera.look_at(Vector3(-3.2,1.62,.0))
	await shot("timber-aged")
	camera.global_transform=view
	t.decorate(t.get_node("West"),false)
	var w=t.get_node("West/Weather")
	w.target_rain=1.
	for i in 50:w.advance(.1)
	var rain=await shot("03-rain")
	var field=t.get_node("West/Field")
	field.view=1
	await shot("wet-mask")
	field.view=5
	await shot("pool-mask")
	field.view=0
	w.target_rain=0.
	for i in 9:w.advance(.1)
	await shot("04-after")
	for i in 125:w.advance(.1)
	await shot("05-dried")
	t.night(true)
	await shot("06-night")
	stats.difference=Report.compare(dry,rain,folder.path_join("dry-rain"))
	Report.write(folder.path_join("metrics.json"),JSON.stringify(stats,"  "))
	t.free()
	await frames()
	var gallery=load("res://examples/materials/material_gallery.tscn").instantiate()
	root.add_child(gallery)
	await shot("gallery")
	gallery.free()
	await process_frame
	quit(int(failed))
