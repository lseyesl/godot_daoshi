extends SceneTree
## Exercise the actual renderer's LOD selection by changing distance at fixed FOV.
const IDS=["prop_ceramic_jar","barrel","prop_wash_basin","prop_grain_sack","prop_woven_basket","lantern","prop_handcart"]
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	var folder=args[0]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	RenderingServer.render_loop_enabled=false
	var cam=Camera3D.new()
	root.add_child(cam)
	var light=DirectionalLight3D.new()
	root.add_child(light)
	light.rotation_degrees=Vector3(-44,-28,0)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("b2aa98")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.47
	cam.environment=env
	var results={}
	var masks={}
	var failed=false
	for key in IDS:
		var item=load("res://scenes/parts/props/"+key+".tscn").instantiate()
		root.add_child(item)
		var model=item.get_node("Visual")
		var bounds=model.mesh.get_aabb()
		var center=bounds.get_center()
		var counts=[]
		var marker={}
		var direction=Vector3(.49,.46,1.).normalized()
		for d in [1.,3.,5.,8.,10.,14.,18.,22.,28.,35.,48.,72.]:
			cam.position=center+direction*d
			cam.look_at(center)
			await process_frame
			RenderingServer.force_draw()
			var count=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
			counts.append(count)
			marker[count]=true
		print(key," ",counts)
		results[key]=counts
		if args[1]!="old":
			if marker.size()!=3 or counts[0]!=counts[1] or counts[0]!=counts[2]:failed=true
			for j in range(1,counts.size()):
				if counts[j]>counts[j-1] or counts[j]==0:failed=true
			if "mask" in args:
				masks[key]=await silhouettes(cam,model,center,direction)
				for iou in masks[key]:
					if iou<.85:failed=true
		cam.position=center+direction*bounds.size.length()*.75
		cam.look_at(center)
		await process_frame
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png(folder+"/"+args[1]+"-item-"+key+".png")
		item.free()
	FileAccess.open(folder+"/"+args[1]+"-levels.json",FileAccess.WRITE).store_string(JSON.stringify(results))
	if not masks.is_empty():
		FileAccess.open(folder+"/silhouettes.json",FileAccess.WRITE).store_string(JSON.stringify(masks))
	quit(1 if failed else 0)

# At each distance compare the actual rendered outline against forced full detail.
func silhouettes(cam,model,center,direction):
	root.transparent_bg=true
	var scores=[]
	for d in [8.,18.]:
		cam.position=center+direction*d
		cam.look_at(center)
		var frames=[]
		for bias in [1.,128.]:
			model.lod_bias=bias
			await process_frame
			RenderingServer.force_draw()
			frames.append(root.get_texture().get_image())
		var both=0
		var either=0
		for y in frames[0].get_height():
			for x in frames[0].get_width():
				var a=frames[0].get_pixel(x,y).a>.5
				var b=frames[1].get_pixel(x,y).a>.5
				if a and b:both+=1
				if a or b:either+=1
		scores.append(float(both)/max(1,either))
	model.lod_bias=1.
	root.transparent_bg=false
	print("silhouette ",model.mesh.resource_name," ",scores)
	return scores
