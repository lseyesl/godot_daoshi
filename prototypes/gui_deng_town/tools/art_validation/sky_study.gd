extends SceneTree
const Report=preload("res://addons/art_validation/report.gd")
var folder:String
var scene
var sky
var camera
var weather
var rows={}
var failed=false
func _initialize():call_deferred("run")

func shot(name:String,h:float,wet:=0.):
	weather.target_rain=wet
	weather.advance(4. if weather.intensity!=wet else 0.)
	sky.hour=h
	sky.apply_at(h)
	scene.get_node("River").daylight=sky.daylight(h)
	for i in 4:await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	if image.save_png(folder.path_join(name+".png"))!=OK or not Report.valid(image,[960,600]):
		push_error("Invalid capture "+name)
		failed=true
	rows[name]={"hour":h,"rain":weather.intensity,"exposure":sky.atmosphere.tonemap_exposure,"quality":sky.quality,
		"mode":sky.status,"phase":sky.elapsed,"coverage":sky.coverage,"moon":sky.moon_phase,"camera":str(camera.global_transform)}
	print(name)
	return image

func run():
	folder=OS.get_cmdline_user_args()[0]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	scene=load("res://examples/environment/day_night/day_night.tscn").instantiate()
	root.add_child(scene)
	sky=scene.get_node("Sky")
	camera=scene.get_node("Camera")
	weather=scene.get_node("Weather")
	scene.process_mode=Node.PROCESS_MODE_DISABLED
	scene.readout.hide()
	sky.frozen=true
	sky.reset_phase()
	for t in [["dawn",6.+1./3.],["noon",12.],["dusk",17.5],["night",0.]]:
		await shot(t[0]+"-clear",t[1])
		await shot(t[0]+"-rain",t[1],1.)
	await shot("storm-base",17.5,1.)
	sky.lightning=true
	sky.strike()
	await shot("storm-flash",17.5,1.)
	sky.lightning=false
	await shot("storm-reset",17.5,1.)
	sky.coverage=.42
	for sec in [0,12,24]:
		sky.animation_time=sec
		await shot("wind-"+str(sec),12.)
	sky.animation_time=0.
	camera.rotation_degrees=Vector3(28,0,0)
	for i in 9:
		camera.rotation_degrees.y=45.*i
		await shot("turn-"+str(i),0.)
	sky.apply_at(0.)
	camera.look_at(camera.position+sky._material.get_shader_parameter("moon"))
	camera.fov=24.
	sky.coverage=0.
	for phase in [0.,.25,.5,.75]:
		sky.moon_phase=phase
		await shot("moon-"+str(phase),0.)
	sky.moon_phase=.5
	for amount in [0.,.39,1.]:
		sky.coverage=amount
		await shot("cloud-"+str(amount),0.)
	sky.coverage=.39
	camera.fov=64.
	camera.rotation_degrees=Vector3(-12,180,0)
	camera.position=Vector3(0,2.2,0)
	var transform=camera.transform
	camera.position=Vector3(0,2,8)
	camera.rotation_degrees=Vector3(-16,180,0)
	for state in ["off","none","specular","both"]:
		sky.hdri_enabled=state!="off"
		sky.hdri_diffuse=state=="both"
		sky.hdri_specular=state in ["specular","both"]
		await shot("river-"+state,12.)
	camera.transform=transform
	var lib=preload("res://addons/material_library/library.gd").new()
	for i in 3:
		var body=MeshInstance3D.new()
		scene.add_child(body)
		body.position=Vector3((i-1)*1.85,1.25,4.4)
		if i==1:
			body.mesh=BoxMesh.new()
			body.scale=Vector3(1.65,.48,1.65)
			body.material_override=lib.get_material("stone_paving")
		else:
			body.mesh=SphereMesh.new()
			body.scale=Vector3.ONE*1.6
			var mat=StandardMaterial3D.new()
			mat.albedo_color=Color("979797") if i==0 else Color.WHITE
			mat.metallic=1. if i==2 else 0.
			mat.roughness=.06 if i==2 else .96
			body.material_override=mat
	var slab=MeshInstance3D.new()
	scene.add_child(slab)
	slab.position=Vector3(0,.56,3.)
	slab.scale=Vector3(3.,.1,1.3)
	slab.mesh=BoxMesh.new()
	var mat=lib.get_material("stone_paving",{"wet":1.})
	var data=Image.create(4,4,false,Image.FORMAT_RGBA8)
	data.fill(Color.WHITE)
	mat.set_shader_parameter("pools",ImageTexture.create_from_image(data))
	mat.set_shader_parameter("extent",32.)
	mat.set_shader_parameter("field_inverse",Transform3D(Basis.IDENTITY,Vector3.DOWN*.61))
	slab.material_override=mat
	sky.hdri_enabled=true
	for mode in ["off","none","diffuse","specular","both","background"]:
		sky.hdri_enabled=mode!="off"
		sky.hdri_diffuse=mode in ["both","diffuse","background"]
		sky.hdri_specular=mode in ["both","specular","background"]
		sky.hdri_background=.65 if mode=="background" else 0.
		await shot("light-"+mode,12.)
	sky.hdri_background=0.
	for h in [17.5,23.99,0.,.01,6.33]:await shot("blend-"+str(h),h)
	Report.write(folder+"/study.json",JSON.stringify(rows,"  "))
	quit(int(failed))
