extends SceneTree
## Probe every insert outside the room batch, with the same index buffers.
const PARTS=preload("res://scenes/interiors/painted_parts.res")
func _initialize():call_deferred("run")
func run():
	var out=OS.get_cmdline_user_args()[0]
	RenderingServer.render_loop_enabled=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var cam=Camera3D.new()
	root.add_child(cam)
	var light=DirectionalLight3D.new()
	root.add_child(light)
	light.rotation_degrees=Vector3(-45,148,0)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("b2aa98")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.62
	cam.environment=env
	var model=MeshInstance3D.new()
	root.add_child(model)
	var results={}
	var failed=false
	var keys=PARTS.get_meta_list()
	keys.append_array(["table","shelf","stool","prop_oil_lamp"])
	for key in keys:
		if not PARTS.has_meta(key):
			model.mesh=load("res://scenes/parts/props/"+key+".res")
		else:
			var part=PARTS.get_meta(key)
			var arr=[]
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX]=part[0]
			arr[Mesh.ARRAY_NORMAL]=part[1]
			arr[Mesh.ARRAY_COLOR]=part[2]
			arr[Mesh.ARRAY_INDEX]=part[4][0]
			var mesh=ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{.022:part[4][1],.054:part[4][2]})
			var mat=StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo=true
			mesh.surface_set_material(0,mat)
			model.mesh=mesh
		var box=model.mesh.get_aabb()
		var center=box.get_center()
		var counts=[]
		for d in [box.size.length()*.9,9.,22.]:
			cam.position=center+Vector3(.41,.48,-1.).normalized()*d
			cam.look_at(center)
			await process_frame
			RenderingServer.force_draw()
			counts.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
			if counts.size()==1:
				root.get_texture().get_image().save_png(out+"/"+key+".png")
		results[key]=counts
		print(key," ",counts)
		if counts[0]<=counts[1] or counts[1]<=counts[2] or counts[2]==0:failed=true
	FileAccess.open(out+"/lod.json",FileAccess.WRITE).store_string(JSON.stringify(results))
	quit(int(failed))
