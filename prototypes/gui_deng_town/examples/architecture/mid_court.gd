extends Node3D
## Independent, fixed-light comparison. Only change materials between B and C.
const Building = preload("res://addons/procedural_buildings/building.gd")
const Roof = preload("res://addons/procedural_roofs/roof.gd")
const Lane = preload("res://addons/procedural_paths/path.gd")
const Rock = preload("res://addons/procedural_rocks/rock.gd")
const Cover = preload("res://addons/procedural_scatter/scatter.gd")
const Paint = preload("res://addons/art_style/painted.gd")
const VIEWS = [
	[Vector3(2.35,3.37,13.66),Vector3(0,2.03,3.3)],
	[Vector3(-3.35,2.86,6.34),Vector3(-1.67,2.96,3.3)],
	[Vector3(1.19,1.32,8.59),Vector3(-.84,.24,5.19)]]
var camera := Camera3D.new()
var sun := DirectionalLight3D.new()
var items := []
var basic := {}
var finishes := Paint.mid_palette()
var detailed := false
var busy := true
var current := 0
var view_index := 0

func plain(color:String, vertex:=false):
	var mat := StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.vertex_color_use_as_albedo=vertex
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	return mat

func house(at:Vector3, yaw:float, bays:int):
	var h = Building.new()
	h.bays=bays
	h.position=at
	h.rotation.y=yaw
	h.decay=.09
	h.timber=basic.post
	h.plaster=basic.lime
	h.stone_base=basic.foot
	var roof=Roof.new()
	roof.form=Roof.Form.HIP_GABLE
	roof.wood=basic.beam
	roof.tiles=basic.tile
	roof.auto_fit=true
	h.add_child(roof)
	add_child(h)
	items.append_array([h,roof])

func background():
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("b6c1ba")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b0c0cf")
	env.ambient_light_energy=.66
	env.fog_enabled=true
	env.fog_light_color=Color("a0b5b6")
	env.fog_density=.007
	camera.environment=env
	camera.fov=49
	add_child(camera)
	add_child(sun)
	sun.rotation_degrees=Vector3(-39,-23,0)
	sun.light_color=Color("ffebcb")
	sun.light_energy=.84
	sun.shadow_enabled=true
	var ground := MeshInstance3D.new()
	var floor_mesh := BoxMesh.new()
	floor_mesh.size=Vector3(90,.2,90)
	floor_mesh.material=plain("504f3a")
	ground.mesh=floor_mesh
	ground.position.y=-.14
	add_child(ground)
	var tree = preload("res://addons/procedural_trees/detailed_tree.gd").new()
	tree.tag_parts=true
	var palette = preload("res://addons/procedural_trees/paint_profile.gd").new()
	palette.edge_density=.56
	for i in 14:
		var pine := MeshInstance3D.new()
		pine.mesh=palette.finish(tree.build(0,460+i,212),0)
		pine.position=Vector3((i-6)*2.17,0,-6-i%3)
		pine.scale=Vector3.ONE*(1.25+.21*(i%4))
		if i==0: pine.position=Vector3(-6.2,0,-2.82)
		if i==1: pine.position=Vector3(6.0,0,-2.44)
		add_child(pine)

func _ready():
	basic={"post":plain("583426"),"beam":plain("73412c"),"tile":plain("42484b"),
		"lime":plain("b8a78d"),"slab":plain("ffffff",true),"foot":plain("615f54")}
	finishes.foot=Paint.make("tile",1.38,Color(1.25,1.16,1.07),.85)
	finishes.rock=Paint.palette().rock_tinted
	finishes.tile.set_shader_parameter("pigment_scale",Vector3(.73,.82,.94))
	finishes.post.set_shader_parameter("pigment_scale",Vector3(.80,.89,.93))
	finishes.slab.set_shader_parameter("pigment_scale",Vector3(.84,.9,.97))
	background()
	house(Vector3.ZERO,0.,3)
	house(Vector3(-8.21,0,6.8),PI/2,3)
	house(Vector3(8.46,0,7.9),-PI/2,3)
	for side in [-1,1]:
		var lantern=preload("res://scenes/parts/props/lantern.tscn").instantiate()
		add_child(lantern)
		lantern.position=Vector3(side*1.22,2.49,3.45)
		var arm=MeshInstance3D.new()
		var crossbar=BoxMesh.new()
		crossbar.size=Vector3(.47,.095,.56)
		crossbar.material=basic.beam
		arm.mesh=crossbar
		arm.position=Vector3(side*1.34,2.945,3.265)
		add_child(arm)
		var hanger=MeshInstance3D.new()
		var peg=CylinderMesh.new()
		peg.top_radius=.019
		peg.bottom_radius=.019
		peg.height=.35
		peg.radial_segments=6
		peg.material=basic.beam
		hanger.mesh=peg
		hanger.position=lantern.position+Vector3.UP*.272
		add_child(hanger)
		var lamp=OmniLight3D.new()
		add_child(lamp)
		lamp.position=lantern.position-Vector3.UP*.23
		lamp.light_color=Color("ffc073")
		lamp.omni_range=2.56
		lamp.light_energy=.54
	var path=Lane.new()
	path.curve=Curve3D.new()
	for pos in [Vector3(0,0,2.98),Vector3(.06,0,5.5),Vector3(.8,0,9),Vector3(0,0,16)]:
		path.curve.add_point(pos)
	path.stone=basic.slab
	add_child(path)
	items.append(path)
	for side in [-1,1]:
		for i in 4:
			var rock=Rock.new()
			rock.form=i%3
			rock.rock_seed=712+side*5+i
			rock.dimensions=Vector3(1.27,.63+.25*sin(i+side),1.39)*(1.45-.21*i)
			rock.rotation=Vector3(.18*cos(i),side*.73*i,.24*sin(i+side))
			rock.position=Vector3(side*(3.54+.58*sin(2.*i)),-.095,4.4+i*1.04)
			add_child(rock)
			items.append(rock)
	for kind in 4:
		var cover=Cover.new()
		cover.cover=kind
		cover.position=Vector3(0,-.034,7.4)
		cover.area=Vector2(9.7,8)
		cover.count=[34,126,84,12][kind]
		if kind==0: cover.scale_range=Vector2(.34,.66)
		cover.spacing=.29
		cover.seed_value=613+kind
		cover.avoid_layout=true
		add_child(cover)
		items.append(cover)
	for j in 3: await get_tree().process_frame
	aim(0)
	var args=OS.get_cmdline_user_args()
	if args.is_empty():
		await choose(2)
	else:
		await shoot(args[0])

func aim(idx:int):
	view_index=idx
	camera.position=VIEWS[idx][0]
	camera.look_at(VIEWS[idx][1])

func choose(idx:int):
	busy=true
	current=idx
	if detailed!=(idx>0):
		detailed=idx>0
		for obj in items: obj.mid_poly=detailed
		for j in 3: await get_tree().process_frame
	for obj in items:
		if obj is Rock:
			obj.material_override=finishes.rock if idx==2 else null
			continue
		for child in obj._output.get_children():
			var mesh:Mesh
			if child is MultiMeshInstance3D: mesh=child.multimesh.mesh
			if child is MeshInstance3D: mesh=child.mesh
			if not mesh: continue
			var key=basic.find_key(mesh.surface_get_material(0))
			if key!=null: child.material_override=finishes[key] if idx==2 else null
	busy=false

func _input(event):
	if busy or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode==KEY_TAB: aim((view_index+1)%VIEWS.size())
	if event.keycode in [KEY_1,KEY_2,KEY_3]: choose(event.keycode-KEY_1)

func shoot(folder):
	DirAccess.make_dir_recursive_absolute(folder)
	var rows={}
	for v in VIEWS.size():
		aim(v)
		var state=[str(camera.transform),camera.fov,str(sun.transform),sun.light_energy,camera.environment.tonemap_exposure]
		for i in 3:
			await choose(i)
			busy=true
			for j in 2: await RenderingServer.frame_post_draw
			var id="%s-%s"%[["court","eaves","lane"][v],"ABC"[i]]
			if state!=[str(camera.transform),camera.fov,str(sun.transform),sun.light_energy,camera.environment.tonemap_exposure] or get_viewport().get_texture().get_image().save_png(folder.path_join(id+".png"))!=OK:
				get_tree().quit(1)
				return
			rows[id]={"camera_and_light":state,"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
			print(id," ",rows[id].draws)
	FileAccess.open(folder.path_join("frames.json"),FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	get_tree().quit()
