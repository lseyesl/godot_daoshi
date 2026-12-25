extends SceneTree
## Fixed six-resident benchmark. Run with GL Compatibility and vsync disabled.
const Resident=preload("res://scripts/characters/resident.gd")
const IDS=Resident.IDS

func _initialize():
	run.call_deferred()

func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var actors=[]
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=1.32
	cam.position=Vector3(0,.06,3)
	var light=DirectionalLight3D.new()
	root.add_child(light)
	light.rotation_degrees=Vector3(-28,-32,0)
	for i in IDS.size():
		var actor=Resident.new()
		root.add_child(actor)
		actor.setup(IDS[i])
		actor.position.x=(i-2.5)*.62
		actor.perform("Stride",0.)
		actors.append(actor)
		var surfaces=0
		var tris=0
		for part in actor.model.find_children("*","MeshInstance3D",true,false):
			surfaces+=part.mesh.get_surface_count()
			for j in part.mesh.get_surface_count():
				tris+=maxi(part.mesh.surface_get_array_len(j),part.mesh.surface_get_array_index_len(j))/3
		print(actor.name," tris ",tris," surfaces ",surfaces)
	for i in 8:await RenderingServer.frame_post_draw
	var times=[]
	for i in 48:
		var start=Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		times.append((Time.get_ticks_usec()-start)*.001)
	times.sort()
	print("median ",times[24]," p90 ",times[43]," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	if OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
