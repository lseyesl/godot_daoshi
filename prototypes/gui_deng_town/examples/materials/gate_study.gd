extends "painted.gd"
const Detail = preload("gate_detail.gd")
var structure := Detail.new()
var garden := Detail.new()
var coatings := {}
var stock := {}
var variant := 0

func start_sample():
	await super.start_sample()
	busy = true
	while trees.task >= 0:
		OS.delay_msec(2)
		trees.update_view(town.player.camera.global_position)
	town.process_mode = Node.PROCESS_MODE_DISABLED
	town.sky.frozen=true
	for bank in town.ambience_driver.banks: bank.frozen=true
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	stock={"post":palette.wood_tinted,"beam":palette.wood_tinted,"tile":palette.tile_grey,
		"lime":palette.plaster_lime,"slab":palette.rock_tinted,"base":palette.rock_tinted,"brass":metal}
	structure.build(self)
	garden.build(self,true)
	garden.nodes.leaf.material_override=metal
	var ids = ["post","beam","tile","lime","base","slab"]
	for i in ids.size():
		var mat := ShaderMaterial.new()
		mat.shader=preload("gate_finish.gdshader")
		mat.set_shader_parameter("kind",i)
		mat.set_shader_parameter("strokes",[Paint.PAINT.wood,Paint.PAINT.wood,Paint.PAINT.tile,Paint.PAINT.plaster,Paint.PAINT.plaster,Paint.PAINT.plaster][i])
		mat.set_shader_parameter("patches",Paint.PAINT.plaster)
		coatings[ids[i]]=mat
	show_variant(0)
	busy=false
	var folder := OS.get_environment("GATE_OUT")
	if not folder.is_empty(): await capture(folder)

func show_variant(i:int):
	variant=i
	for key in structure.nodes:
		var m:MeshInstance3D=structure.nodes[key]
		m.visible=i>0
		m.material_override=coatings[key] if i>=2 and coatings.has(key) else stock[key]
	garden.nodes.leaf.visible=i==3

func _input(event):
	if busy or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode>=KEY_1 and event.keycode<=KEY_4:
		show_variant(event.keycode-KEY_1)

func capture(folder:String):
	busy=true
	DirAccess.make_dir_recursive_absolute(folder)
	var rows={}
	var cam=town.player.camera
	var fixed=[]
	for i in 4:
		show_variant(i)
		for j in 3: await RenderingServer.frame_post_draw
		var lamp_data=[]
		for l in find_children("*","Light3D",true,false):
			lamp_data.append([str(l.global_transform),str(l.light_color),l.light_energy,l.visible])
		var env:Environment=cam.environment
		var state=[str(cam.global_transform),cam.fov,town.clock.hour,env.tonemap_exposure,env.fog_density,hash(lamp_data)]
		if i==0: fixed=state
		if state!=fixed:
			push_error("Camera or light drift")
			get_tree().quit(1)
			return
		var label="ABCD"[i]
		var img=get_viewport().get_texture().get_image()
		if img.save_png(folder.path_join(label+".png"))!=OK:
			get_tree().quit(1)
			return
		rows[label]={"state":state,"lights":lamp_data.size(),"added_triangles":(structure.count if i>0 else 0)+(garden.count if i==3 else 0),"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)}
		print(label,rows[label])
	FileAccess.open(folder.path_join("capture.json"),FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	get_tree().quit()
