extends Node
const Paint = preload("res://addons/art_style/painted.gd")
var town
var trees
var palette := {}
var wet_override := -1.
var previous_lantern
var water
var previous_wet := -1.
var index := 0
var busy := true
var style = preload("res://addons/art_style/style.gd").new()
var accents := []
var original_env:Environment
var active := false
var finish := CanvasLayer.new()

func _ready():
	finish.layer = -1
	add_child(finish)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wash := ShaderMaterial.new()
	wash.shader = preload("res://addons/art_style/gouache.gdshader")
	wash.set_shader_parameter("strokes",preload("res://addons/art_style/paint/plaster.png"))
	rect.material = wash
	finish.add_child(rect)
	finish.hide()
	start_sample()

func start_sample():
	town = preload("res://scenes/one_night.tscn").instantiate()
	town.painted_trees = false
	add_child(town)
	town.set_physics_process(false)
	town.set_process_input(false)
	town.set_process_unhandled_input(false)
	town.player.playback_enabled = false
	town.arrived = true
	for i in 4: await get_tree().physics_frame
	for layer in town.find_children("*","CanvasLayer",true,false):
		layer.hide()
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		setup(index)
		apply(true)
		busy = false
		return
	DirAccess.make_dir_recursive_absolute(args[0])
	for i in 3:
		setup(i)
		await shoot(args[0], "base")
		apply(true)
		# Offline capture only. Do not advance weather or animation for every bake.
		while trees.task >= 0:
			OS.delay_msec(2)
			trees.update_view(town.player.camera.global_position)
		await shoot(args[0], "paint")
		if i == 1:
			var saved_light:Vector4 = water.lantern
			water.lantern = Vector4.ZERO
			await shoot(args[0], "no-glint")
			water.lantern = saved_light
			wet_override = 0.
			update_paving()
			await shoot(args[0], "dry")
			wet_override = -1.
		apply(false)
	get_tree().quit()

func shoot(folder:String, kind:String):
	for j in 4: await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	print(index,kind," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	if img.save_png(folder.path_join("%d-%s.png" % [index+1,kind])) != OK:
		push_error(folder)

func setup(i:int):
	index = i
	wet_override = -1.
	town.ambience_driver.water = .08 if i == 0 else .89
	var p = town.player
	var cam = p.camera
	p.visible = i != 0
	town.clock.hour = 15. if i == 0 else 21.
	if i == 0:
		p.position = Vector3(2,0,25)
		cam.global_position = Vector3(3,3.1,29.6)
		cam.look_at(Vector3(1,1.1,-10))
	elif i == 1:
		p.position = Vector3(2,0,-3)
		var v:Vector3 = Vector3(-.1,1.3,-9)-p.position
		p.orbit_yaw = atan2(-v.x,-v.z)
		p.orbit_pitch = asin(v.normalized().y)-.14
		p.model.rotation.y = atan2(v.x,v.z)
		for j in 55: p.update_camera()
	else:
		p.position = Vector3(1.55,.02,-6.8)
		town.request_interaction("umbrella/take")
		p.position = Vector3(-6,.45,6)
		town.clock.hour = 15.
		town.request_interaction("umbrella/dusk")
		town.clock.cue_remaining = 0.
		town.umbrella.advance(.1)
		town.clock.hour = 21.
		p.position = Vector3(-5.,.12,3.8)
		p.velocity = Vector3.FORWARD*3.
		for j in 3: town.umbrella.advance(.1)
		p.velocity = Vector3.ZERO
		for j in 10: town.umbrella.advance(.1)
		cam.global_position = Vector3(-6.7,1.8,2.8)
		cam.look_at(Vector3(-5.,.62,4.8))
	town.refresh_clock(6.)
	town.set_apparitions_night(town.clock.is_night())
	town.update_hillside_lighting()
	print(cam.global_position)
	original_env = cam.environment
	style.bindings.clear()
	water = town.get_node("Valley").main_river
	var slopes = town.get_node_or_null("Valley/Slopes")
	if slopes:
		for batch in slopes.get_children():
			if not batch is MultiMeshInstance3D or batch.material_override: continue
			var id = slopes.meshes.find_key(batch.multimesh.mesh)
			if id != null and (id < 16 or id >= slopes.CLIFF_START):
				style.bind(batch,-1,"rock_tinted")
	if index == 0:
		# The approach and town paving meet directly under the entry camera.
		style.bind_library(town.get_node("Valley/PilgrimRoad"))
	for m in town.get_node("Town").find_children("*","MeshInstance3D",true,false):
		if not m.mesh or m.mesh.has_meta("tree_recipe") or m.material_override: continue
		if m.global_position.distance_to(cam.global_position)>38.: continue
		for s in m.mesh.get_surface_count():
			var a = m.get_active_material(s)
			if not a: continue
			var id:String = a.get_meta("ml_id","")
			if a is ShaderMaterial and a.shader == preload("res://addons/environment_materials/surface.gdshader"):
				id = ["plaster_lime","wood_aged","stone_moss","tile_grey","paving_tinted",""][a.get_shader_parameter("family")]
			elif a is StandardMaterial3D and not a.emission_enabled and not a.transparency:
				id = {"tile":"tile_grey","wood":"wood_aged","timber":"wood_aged","lime":"plaster_lime","stone":"stone_moss"}.get(a.resource_name.get_slice("_",0),id)
			style.bind(m,s,id)
	for batch in town.walk.get_children():
		if not batch is MultiMeshInstance3D: continue
		var mm = batch.multimesh
		if mm.use_colors or mm.mesh.get_rid() == town.walk.roof_mesh.get_rid():
			style.bind(batch,-1,"wood_tinted" if mm.use_colors else "tile_grey")
		elif mm.mesh.get_meta("art_surface","") == "rock_tinted":
			style.bind(batch,-1,"rock_tinted")
		elif mm.mesh is BoxMesh and mm.mesh.material.albedo_texture:
			style.bind(batch,-1,"plaster_lime")

func light(at:Vector3, color:Color, energy:float, radius:float):
	var lamp := OmniLight3D.new()
	add_child(lamp)
	lamp.global_position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = radius
	accents.append(lamp)

func update_paving():
	var wet:float = wet_override if wet_override >= 0. else town.ambience_driver.water
	if not is_equal_approx(previous_wet,wet):
		Paint.moisture(palette,wet)
		previous_wet = wet

func _process(_delta):
	if active: update_paving()

func apply(enabled:bool):
	if trees:
		trees.free()
		trees = null
		water.lantern = previous_lantern
		palette.clear()
	active = enabled
	finish.visible = enabled
	style.restore()
	for lamp in accents: lamp.free()
	accents.clear()
	var cam = town.player.camera
	cam.environment = original_env
	if not enabled: return
	palette = Paint.palette()
	previous_wet = -1.
	update_paving()
	style.apply_profile("oriental_painted",palette)
	trees = preload("res://scripts/world/town_trees.gd").install(town)
	trees.update_view(cam.global_position)
	previous_lantern = water.lantern
	if index == 1:
		# Hang a spare paper lantern on the river-facing beam for this sample.
		var lantern = preload("res://scenes/parts/props/lantern.tscn").instantiate()
		add_child(lantern)
		accents.append(lantern)
		lantern.global_position = Vector3(9.16,3.55,-21.26)
		var pos:Vector3 = lantern.global_position-Vector3.UP*.25
		light(pos,Color("ffad52"),1.68,4.3)
		water.lantern = Vector4(pos.x,pos.y,pos.z,1.28)
	var env:Environment = town.town_environment.duplicate()
	cam.environment = env
	env.fog_enabled = true
	env.fog_light_color = Color("879c95" if index==0 else "284058")
	env.fog_density = .009 if index==0 else .010
	if index==0:
		light(Vector3(2.25,3.4,23.),Color("ffe0aa"),1.22,6.)
	elif index==1:
		light(Vector3(1.78,1.56,-7.7), Color("ffae50"), 2.35,3.7)
		light(Vector3(4.8,3.,-9.), Color("669eff"), 2.,7.)
	elif index==2:
		light(Vector3(-5.7,2.2,6.2),Color("ffba73"),.62,3.1)
		light(Vector3(-6.6,1.8,2.65),Color("ffce8c"),.62,3.1)
		light(Vector3(-3.2,2.9,6.6),Color("87c7ee"),1.9,6.)

func _input(event):
	if busy or not event is InputEventKey or event.echo or not event.pressed: return
	if event.keycode == KEY_W and active:
		wet_override = 0. if previous_wet > .5 else 1.
		update_paving()
	if event.keycode == KEY_SPACE: apply(not active)
	if event.keycode in [KEY_1,KEY_2,KEY_3]:
		busy = true
		index = event.keycode-KEY_1
		apply(false)
		town.queue_free()
		await get_tree().process_frame
		start_sample()
