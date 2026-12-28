extends SceneTree
## Render the baked materials themselves, independent of time and town weather.
const Sites=preload("res://scripts/world/masters/studies/placements.gd")
var sample:=MeshInstance3D.new()

func _initialize():call_deferred("run")

func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("cad2c9")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy=.66
	world.environment=env
	root.add_child(world)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-43,-31,0)
	root.add_child(sun)
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(sample)
	var passed:=0
	var blends:=0
	var fade=Sites.Handoff.new()
	sample.add_child(fade)
	for k in Sites.Catalog.NAMES.size():
		camera.size=10.8 if k==1 else 8.55
		camera.position=Vector3(1.2,3.4,12)
		camera.look_at(Vector3(.7 if k==2 else 0.,3.72 if k==1 else 3.15,0))
		var levels=Sites.Catalog.read_pack(Sites.path(k))
		var silhouette:=PackedByteArray()
		for i in levels.size():
			sample.mesh=levels[i]
			var mat:ShaderMaterial=sample.mesh.surface_get_material(0)
			mat.set_shader_parameter("wind_strength",1.2)
			var calm:Image=await capture(mat,.35)
			var gust:Image=await capture(mat,2.)
			var mask:=coverage(calm)
			var delta:=0
			var union:=0
			if i>0:
				fade.begin(levels,i-1,i)
				var pair=sample.mesh
				fade.set_process(false)
				var start:=coverage(await capture(mat,.35))
				fade.advance(fade.DURATION*.5)
				var mid:=coverage(await capture(mat,.35))
				fade.begin(levels,i,i-1)
				fade.set_process(false)
				if fade.coarse!=.5 or sample.mesh!=pair or coverage(await capture(mat,.35))!=mid:
					push_error("Midpoint changed on reversal")
					continue
				fade.advance(fade.DURATION)
				fade.begin(levels,i,i-1)
				fade.set_process(false)
				var end:=coverage(await capture(mat,.35))
				fade.finish()
				if start!=silhouette or end!=mask:
					push_error("Handoff endpoint mismatch")
					continue
				var missed:=0
				var incoming:=0
				for j in mask.size():
					if mask[j]!=silhouette[j]:
						delta+=1
						if mask[j]==mid[j]:incoming+=1
					elif mask[j]!=mid[j]:missed+=1
					if mask[j] or silhouette[j]:union+=1
				var ratio=float(incoming)/maxi(1,delta)
				print(Sites.Catalog.NAMES[k]," to LOD",i," IoU ",1.-float(delta)/maxi(1,union)," mixed ",ratio," missed ",missed)
				if ratio>.4 and ratio<.6 and missed==0:blends+=1
			silhouette=mask
			if mask.has(1) and calm.get_data()!=gust.get_data():passed+=1
			else:push_error("No visible wind for %s LOD%d"%[Sites.Catalog.NAMES[k],i])
	print("Wind checks passed ",passed,"/16")
	print("Transition checks passed ",blends,"/12")
	quit(int(passed!=16 or blends!=12))

func capture(mat:ShaderMaterial,phase:float)->Image:
	mat.set_shader_parameter("wind_clock",phase)
	for i in 2:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func coverage(frame:Image)->PackedByteArray:
	var mask:=PackedByteArray()
	var bg:=frame.get_pixel(0,0)
	for y in frame.get_height():
		for x in frame.get_width():
			mask.append(int(frame.get_pixel(x,y)!=bg))
	return mask
