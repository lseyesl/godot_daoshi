extends Node3D
## Fixed-light facade comparison. The same scene can capture the legacy generator.
const House = preload("res://addons/procedural_buildings/building.gd")
const Roof = preload("res://addons/procedural_roofs/roof.gd")
const Paint = preload("res://addons/art_style/painted.gd")
const TITLES = ["house","inn","shop","shrine","temple","window","door"]
const WEAR = [.24,.43,.64,.39,.25,.78,.38]
var house = House.new()
var roof = Roof.new()
var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var active := true
var lived := true
var idx := 0
var busy := true
var records := {}

func _ready():
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("a6b4ac")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b4c6d6")
	env.ambient_light_energy=.72
	env.fog_enabled=true
	env.fog_light_color=Color("899fa3")
	env.fog_density=.005
	cam.environment=env
	cam.fov=40
	add_child(cam)
	sun.rotation_degrees=Vector3(-38,-32,0)
	sun.light_color=Color("ffe7bf")
	sun.light_energy=.91
	sun.shadow_enabled=true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var base := BoxMesh.new()
	base.size=Vector3(160,.2,160)
	base.material=Paint.make("stone",3.7,Color(.66,.71,.67),.88)
	ground.mesh=base
	ground.position.y=-.114
	add_child(ground)
	var mat=Paint.mid_palette()
	mat.post.set_shader_parameter("pigment_scale",Vector3(.79,.86,.90))
	mat.tile.set_shader_parameter("pigment_scale",Vector3(.73,.82,.94))
	house.mid_poly=true
	house.timber=mat.post
	house.trim=mat.beam
	house.plaster=mat.lime
	house.stone_base=Paint.make("tile",1.5,Color(1.25,1.16,1.07),.85)
	roof.wood=mat.beam
	roof.tiles=mat.tile
	roof.auto_fit=true
	roof.mid_poly=true
	house.add_child(roof)
	add_child(house)
	var folder := OS.get_environment("TIMBER_OUT")
	if folder.is_empty():
		await select(0,true)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	var modern := OS.get_environment("TIMBER_BASE")!="1"
	lived=modern and OS.get_environment("TIMBER_V24")!="1"
	for i in TITLES.size():
		await select(i,modern)
		await capture(folder,TITLES[i])
	if modern and lived:
		for i in 3:
			await select(0,true,[0.,.52,1.][i])
			await capture(folder,"wear%d"%i)
	FileAccess.open(folder.path_join("metrics.json"),FileAccess.WRITE).store_string(JSON.stringify(records,"  "))
	get_tree().quit()

func select(i:int, enabled:bool, wear:float=-1.):
	busy=true
	idx=i
	active=enabled
	house.style=i if i<5 else 0
	house.apply_preset()
	house.seed_value=41+house.style*17
	house.decay=WEAR[i] if wear<0. else wear
	house.open_door=i not in [3,6]
	house.exterior_only=i in [3,6]
	roof.form=[0,2,1,2,3][house.style]
	roof.overhang=.94 if house.style>=3 else .72
	roof.rise=[1.6,2.,1.4,2.5,3.1][house.style]
	if "crafted_facade" in house: house.crafted_facade=enabled
	house.household_details=enabled and lived
	house.weathering=(.53+.45*house.decay) if enabled and lived else 0.
	roof.crown=house.style+1 if enabled and lived else 0
	roof.gable_finish=house.plaster
	var width:float=house.bay_width*house.bays
	var front:float=house.depth*.5
	var h:float=house.storey*house.floors
	cam.position=Vector3(width*.25,h*.76+1.25,front+maxf(width*1.07,(h+roof.rise)*1.72))
	cam.look_at(Vector3(0,(h+roof.rise)*.48,front-.6))
	if i>=5:
		var x:= -3. if i==5 else 0.
		cam.position=Vector3(x+1.18,1.85,front+4.27)
		cam.look_at(Vector3(x,1.47,front))
	for frame in 3: await get_tree().process_frame
	busy=false

func roof_triangles(node:Node) -> int:
	var count:=0
	if node is MultiMeshInstance3D:
		count+=node.multimesh.instance_count*node.multimesh.mesh.get_faces().size()/3
	elif node is MeshInstance3D and node.mesh:
		count+=node.mesh.get_faces().size()/3
	for child in node.get_children(true):
		count+=roof_triangles(child)
	return count

func capture(folder:String,label:String):
	busy=true
	for j in 2: await RenderingServer.frame_post_draw
	var image=get_viewport().get_texture().get_image()
	if image.save_png(folder.path_join(label+".png"))!=OK:
		get_tree().quit(1)
		return
	var tris:=0
	for child in house._output.get_children():
		if child is MultiMeshInstance3D:
			tris+=child.multimesh.instance_count*child.multimesh.mesh.get_faces().size()/3
		elif child is MeshInstance3D and child.mesh:
			tris+=child.mesh.get_faces().size()/3
	records[label]={"view":[str(cam.transform),cam.fov,str(sun.transform),sun.light_energy,str(sun.light_color),cam.environment.ambient_light_energy,cam.environment.tonemap_exposure],"body":tris,"roof":roof_triangles(roof),"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)}
	print(label," ",tris)

func _input(event):
	if busy or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode>=KEY_1 and event.keycode<=KEY_7: select(event.keycode-KEY_1,active)
	elif event.keycode==KEY_V:
		lived=not lived
		select(idx,true,house.decay)
	elif event.keycode==KEY_SPACE: select(idx,not active,house.decay)
	elif event.keycode==KEY_W: select(idx,active,0. if house.decay>=.99 else minf(1.,house.decay+.25))
