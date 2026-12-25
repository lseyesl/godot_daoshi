extends Node3D

const AUDIO := preload("res://scripts/town_audio.gd")
const PLAYER := preload("res://scripts/player.gd")
const LANTERN := preload("res://scenes/parts/props/lantern.tscn")
@onready var sky = preload("res://addons/day_night/sky.gd").new()
const Quest = preload("res://addons/story_runtime/quest.gd")
@export var quest:Quest = preload("res://story/prologue.tres")
var ITEMS := {}
var residents
const Presentation=preload("res://addons/story_runtime/presentation.gd")
@export var cues:Presentation=preload("res://story/presentation.tres")
var captions:=preload("res://addons/story_runtime/captions.gd").new()
@onready var town: Node3D = $Town
@onready var markers: Node3D = $Town/Markers
@onready var hillside = $Town/TempleHillside
@onready var apparitions: Node3D = $Apparitions
@onready var clock = $Town/TempleHillside/RuinedTemple/TownClock
const Interaction = preload("res://addons/story_runtime/interaction.gd")
const Prop = preload("res://addons/story_runtime/prop.gd")
var lantern_prop := Prop.new()
var actors := preload("res://addons/story_runtime/actors.gd").new()
@export var painted_trees := true
var tree_lod
var innkeeper
@onready var keeper_face := preload("res://scripts/characters/innkeeper_performance.gd").new()
var extra_step
var arrival_air
var horror_audio
var survival
var player: CharacterBody3D
var item_nodes: Dictionary = {}
const Region=preload("res://addons/story_runtime/region.gd")
var regions:={}
var anchors := preload("res://addons/story_runtime/anchors.gd").new()
var episodes=preload("res://scripts/episodes.gd").new()
@onready var dwellings=preload("res://scripts/dwellings.gd").new()
@onready var wildlife=preload("res://scripts/runtime/town_wildlife.gd").new()
var passage=preload("res://scripts/episodes/prologue/return_memory.gd").new()
var state := preload("res://addons/story_runtime/state.gd").new()
var found:Dictionary:
	get:
		if not state.run.has("items"):state.run.items = {}
		return state.run.items
var hanging_lantern: Node3D
var ritual_done:bool:
	get:return state.run.get("lamp",false)
	set(value):state.run.lamp = value
var arrived:bool:
	get:return state.run.get("arrived",false)
	set(value):state.run.arrived = value
var capture_mouse := true
@onready var prompt := Label.new()
@onready var journal := Label.new()
@onready var controls := Label.new()
@onready var clock_label := Label.new()
var phase_notice := 0.0
var target: String
var field_guide
var using_gamepad := false
var town_environment: Environment
var sky_light: DirectionalLight3D
var soundscape: AUDIO
@onready var score=preload("town_score.gd").new()
var discovery:=preload("res://scripts/runtime/discovery_audio.gd").new()
const INFLUENCE = preload("res://scripts/inn_influence.gd")
@onready var weather=preload("res://addons/environment_materials/weather.gd").new(INFLUENCE.bake(), INFLUENCE.BOUNDS)
@onready var walk=preload("res://scripts/lantern_walk.gd").new()
@onready var echo_caption:=Label.new()
var court_echo=preload("res://scripts/court_echo.gd").new()
var echo_time:=-1.
var echoes:=0
var threshold:AudioStreamPlayer3D
var desk_light:OmniLight3D
@export var porch_shadows:=false
var ambience_driver=preload("res://scripts/town_atmosphere.gd").new()
var director=preload("res://addons/lighting_director/director.gd").new()
var inner=preload("res://scripts/inner_bell.gd").new()
var hook_light:OmniLight3D
var cycle:int:
	get:return state.memory.get("cycle",0)
	set(value):state.memory.cycle = value
var tension:=0.
@onready var exploration := preload("res://scripts/exploration_director.gd").new()

func _ready() -> void:
	var errors:=preload("res://story/validate.gd").check(quest,cues)
	if not errors.is_empty():
		push_error(str(errors))
		set_physics_process(false)
		set_process_input(false)
		return
	Interaction.bind("turn_hill",KEY_LEFT,JOY_BUTTON_DPAD_LEFT)
	Interaction.bind("turn_bridge",KEY_RIGHT,JOY_BUTTON_DPAD_RIGHT)
	for actor in get_children()+apparitions.get_children():
		if actor.has_meta("actor_id"):actors.register(actor)
	innkeeper=actors.actor("InnkeeperSpawn")
	if not innkeeper or not actors.actor("FerryWorker") or not actors.errors.is_empty():
		push_error("Invalid actor bindings "+str(actors.errors))
		set_physics_process(false)
		return
	add_child(keeper_face)
	captions.label=echo_caption
	clock.lock_duration=cues.phase_lock
	clock.dawn_duration=cues.dawn_lock
	anchors.scan(self)
	if not anchors.require(["town.spawn","town.entry","bridge.hook","bridge.span","temple.bell","temple.drum","temple.hide","inn.room"]):
		push_error(str(anchors.errors))
		set_physics_process(false)
		return
	var quarter=preload("res://scripts/old_streets.gd").new()
	hillside.ground_banks($Valley)
	quarter.name="Terraces"
	quarter.weather=weather
	town.add_child(quarter)
	director.wind_sources=[quarter.wind,walk.wind,hillside.wind,$Valley/NorthLake.wind]
	# Centre, half extent, blend distance, local colour, haze and exposure ratios.
	director.zones=[
		[Vector3(-3,1,10),Vector3(4,2,3),6.,Color("302b2c"),.95,1.04],
		[Vector3(-3,1,-8.5),Vector3(2.4,2,2),1.7,Color("946141"),.44,1.1],
		[Vector3(-7,1,-1.45),Vector3(2,2,1.7),1.7,Color("a3a18c"),.62,1.05],
		[Vector3(10,0,-30),Vector3(4,3,4),6.,Color("17383e"),1.32,.98],
		[Vector3(48,9,-34),Vector3(5,6,10),7.,Color("244538"),1.18,.96],
		[Vector3(73,20,-23),Vector3(5,4,4),6.,Color("334874"),1.31,.94],
		[Vector3(136,34,-27),Vector3(3,3,4),2.,Color("7d4028"),.56,1.03]]
	regions.inn=Region.new(anchors.at("inn.room"),AABB(Vector3(-4.8,-.285,-2.93),AUDIO.INN_ROOM.size))
	regions.shop=Region.new(quarter.get_node("PaperLanternWorkshop"),AUDIO.WORKSHOP_ROOM)
	regions.hall=Region.new(clock.get_parent(),AUDIO.HALL_ROOM)
	regions.entry=Region.new(anchors.at("town.entry"),AABB(Vector3(-160,-8,-200),Vector3(400,110,200)))
	regions.inn.bind_grade(director.zones[1],Vector3(-1.32,.965,0))
	regions.shop.bind_grade(director.zones[2],Vector3(-.25,1,0))
	regions.hall.bind_grade(director.zones[6],Vector3(0,2,-7))
	walk.name="LanternWalk"
	town.add_child(walk)
	threshold=AUDIO.emitter(self,"Threshold",Vector3(.24,.14,-8.5),9.,3.)
	regions.inn.follow(threshold,Transform3D(Basis.IDENTITY,Vector3(1.92,.105,0)))
	threshold.volume_db=-6.
	install_inn_stair()
	weather.build_inn($Town/Architecture)
	weather.preset(1)
	batch_static_visuals()
	if painted_trees:
		tree_lod = preload("res://scripts/world/town_trees.gd").install(self)
		director.wind_sources.append(tree_lod)
	light_town()
	for key in quest.items:
		ITEMS[key]=quest.items[key].name
		if not cues.stream(quest.items[key].sound):push_warning("Missing item sound "+key)
	for node:Node3D in get_tree().get_nodes_in_group("town_collectible"):
		if not is_ancestor_of(node):continue
		var id:String=node.get_meta("collect","")
		if item_nodes.has(id) or not ITEMS.has(id):errors.append("Invalid collectible "+id)
		item_nodes[id]=node
	for key in quest.required_items:
		if not item_nodes.has(key):errors.append("Missing collectible "+key)
	if not item_nodes.has("ledger"):errors.append("Missing seal location")
	if not errors.is_empty():
		push_error(str(errors))
		set_physics_process(false)
		return
	player=PLAYER.new()
	player.name="Player"
	player.room=regions.inn
	anchors.at("town.spawn").global_position=$Valley.last_safe
	player.position=to_local(anchors.point("town.spawn"))
	player.spawn=player.position
	add_child(player)
	if $Valley.terrain:
		$Valley.terrain.clipmap_target = player.camera
	soundscape = AUDIO.new()
	soundscape.name = "Soundscape"
	add_child(soundscape)
	discovery.bind(self)
	if (scene_file_path=="res://scenes/main.tscn" or has_meta("campaign")) and not has_meta("director_session"):
		Interaction.bind("toggle_pov",KEY_V,JOY_BUTTON_RIGHT_STICK)
		player.allow_views=true
		player.set_first_person("--first-person" in OS.get_cmdline_user_args())
		extra_step=preload("res://scripts/episodes/prologue/one_more_step.gd").new()
		extra_step.bind(self)
		arrival_air=preload("res://scripts/runtime/arrival_atmosphere.gd").new()
		arrival_air.bind(self)
		survival=preload("res://scripts/runtime/survival.gd").new()
		survival.bind(self)
		if ProjectSettings.get_setting("guideng/audio_horror/enabled",true):
			horror_audio=preload("town_horror_audio.gd").new()
			horror_audio.bind(self)
	dwellings.bind(self,quarter.homes)
	episodes.bind(self)
	wildlife.name="Wildlife"
	add_child(wildlife)
	wildlife.bind(self)
	if player.allow_views:
		residents = preload("res://scripts/runtime/residents.gd").new()
		residents.name = "NightResidents"
		add_child(residents)
	if get_tree().has_meta("town_reset_cue"):
		get_tree().remove_meta("town_reset_cue")
		soundscape.play_feedback(AUDIO.RESET)
	using_gamepad = not Input.get_connected_joypads().is_empty()
	Input.joy_connection_changed.connect(on_joy_connection_changed)
	make_hud()
	inner.setup(self)
	exploration.bridge.setup(self)
	exploration.rite.setup(self,exploration.bridge)
	clock.phase_changed.connect(on_phase_changed)
	set_apparitions_night(clock.is_night())
	refresh_clock(0.0)
	update_hillside_lighting()
	refresh_journal()
	var args=OS.get_cmdline_user_args()
	if player.allow_views and ("--pcvr" in args or "--xr-sim" in args):
		preload("pcvr.gd").new().attach(self,"--xr-sim" in args)
	visual_budget.bind(self)
	add_child(score)
	if not has_meta("director_session"):score.bind(self)
	if player.xr and tree_lod:
		tree_lod.close_range=10.
		tree_lod.middle_range=24.
	if survival and survival.fires.enabled:
		survival.skills=preload("taoist.gd").new()
		survival.skills.bind(self)
	if capture_mouse and DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func has_override(model:MeshInstance3D) -> bool:
	for i in model.get_surface_override_material_count():
		if model.get_surface_override_material(i):return true
	return false

func batch_static_visuals() -> void:
	# Keep editable part instances and collisions. Batch repeated static visuals at runtime.
	var cells := {}
	var compact := {}
	var temple=preload("res://scripts/temple_finish.gd").new()
	court_echo.setup(self,temple.library)
	for mat in temple.library.values():ambience_driver.temple[mat]=mat.get_shader_parameter("dampness")
	var bridge_stone=preload("res://terrain/stone/stone.gd").material(false)
	bridge_stone.vertex_color_use_as_albedo=true
	bridge_stone.vertex_color_is_srgb=true
	bridge_stone.cull_mode=BaseMaterial3D.CULL_DISABLED
	bridge_stone.normal_scale=.36
	ambience_driver.bridge=bridge_stone
	for model: MeshInstance3D in find_children("Visual","MeshInstance3D",true,false):
		if not model.visible:continue
		var part := model.get_parent() as Node3D
		if Prop.dynamic(part) or not part.has_meta("module_id"):
			continue
		if model.material_override or has_override(model):
			continue
		var original=model.mesh
		if model.has_meta("master_kind") or (painted_trees and original.has_meta("tree_recipe")): continue
		if not compact.has(original):
			compact[original]=preload("res://addons/environment_materials/weather.gd").compact_kit(original)
		model.mesh=compact[original]
		# The arched bridge uses stretched kit meshes. Project mineral grain in world metres.
		if part.get_meta("module_id") in ["bridge_span","bridge_rail","bridge_abutment"] and model.mesh!=original:
			model.mesh.surface_set_material(0,bridge_stone)
		var id=part.get_meta("module_id")
		if temple.library.has(id) and model.mesh!=original:
			model.mesh.surface_set_material(0,temple.library[id])
		var point := model.global_position
		var key := "%s_%d_%d" % [part.get_meta("module_id"),floori(point.x/18.0),floori(point.z/18.0)]
		if not cells.has(key):
			cells[key]=[]
		cells[key].append(model)
	var batches := Node3D.new()
	batches.name="StaticVisualBatches"
	add_child(batches)
	for key: String in cells:
		var visuals: Array=cells[key]
		if visuals.size()<2:
			continue
		var multi := MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=visuals[0].mesh
		multi.instance_count=visuals.size()
		var drawing := MultiMeshInstance3D.new()
		drawing.name=key
		drawing.multimesh=multi
		batches.add_child(drawing)
		for i in range(visuals.size()):
			multi.set_instance_transform(i,batches.global_transform.affine_inverse()*visuals[i].global_transform)
			if visuals[i].get_parent().has_meta("swinging"):
				ambience_driver.register_batch(visuals[i],drawing,i)
			visuals[i].hide()

func light_town() -> void:
	sky.autonomous = false
	sky.quality = 2
	ambience_driver.setup_sky(sky)
	add_child(sky)
	town_environment = sky.atmosphere
	sky_light = sky.key
	# Keep a fine cascade across the covered bridge, blend into a softer distant pass.
	sky_light.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sky_light.directional_shadow_split_1=.25
	sky_light.directional_shadow_blend_splits=true
	sky_light.directional_shadow_max_distance=36.
	sky_light.directional_shadow_fade_start=.79
	var porch:=point_light(Vector3.ZERO,Color("#ffc272"),1.9,5.5)
	# A narrow cool return on the upper drum rim. The story pulse remains separate.
	var rim=point_light(clock.get_node("DrumPavilion/Drum/FrontRim").global_position+Vector3(.48,.56,.68),Color("a5c1ca"),.58,1.92)
	rim.distance_fade_enabled=true
	rim.distance_fade_begin=15.
	rim.distance_fade_length=5.
	ambience_driver.bind(self,town.get_node("Terraces"),porch)
	regions.inn.follow(porch,Transform3D(Basis.IDENTITY,Vector3(2.63,2.125,0)))
	desk_light=point_light(Vector3.ZERO,Color("#e49856"),1.1,5)
	regions.inn.follow(desk_light,Transform3D(Basis.IDENTITY,Vector3(-.67,2.465,0)))
	point_light(Vector3(-8.26,1.54,-11.48),Color("#efc080"),.56,2.4)
	point_light(Vector3(-3.82,1.95,-2.85),Color("#8dabc1"),.39,5.2)
	point_light(Vector3(3.40,1.23,-21.05),Color("#9dbacb"),.54,6.8)
	point_light(Vector3(10.64,1.65,-22.8),Color("#7392aa"),.38,5.5)

var visual_budget=preload("res://scripts/runtime/town_visibility.gd").new()

func update_hillside_lighting() -> void:
	var observer=get_viewport().get_camera_3d()
	if observer:visual_budget.update(observer.global_position)
	hillside.update_groves(player.camera.global_position)
	# Keep town shadows intact and hold the near cascade at nine metres.
	var reach=lerpf(36.,26.,smoothstep(31.,55.,player.global_position.x))
	if player.xr:reach*=.68
	if not is_equal_approx(reach,sky_light.directional_shadow_max_distance):
		sky_light.directional_shadow_max_distance=reach
		sky_light.directional_shadow_split_1=9./reach
	var east := player.global_position.x
	var hillside_blend := smoothstep(20.0, 33.0, east)
	var valley := hillside_blend * (1.0 - smoothstep(5.0, 20.0, absf(east - 40.0)))
	var day: float = clock.daylight()
	weather.lighting(day)
	court_echo.lighting(day)
	for sheet in hillside.waterfalls:
		if not is_equal_approx(sheet.daylight,day):sheet.daylight = day
	for water in [$Valley.main_river, $Valley.tributary] + hillside.channels:
		if not is_equal_approx(water.daylight, day):
			water.daylight = day
	var ridge := smoothstep(6.,22.,player.global_position.y)
	ambience_driver.relight(self,day,hillside_blend,valley,ridge)
	ambience_driver.update(self,day)
	director.apply(town_environment,player.global_position,clock.hour,day,cycle,tension)

func set_apparitions_night(night: bool) -> void:
	exploration.phase(self,night)

func on_phase_changed(night: bool) -> void:
	if survival and not night:
		survival.fires.cleanse()
		if survival.skills:survival.skills.clear()
	set_apparitions_night(night)
	phase_notice = 4.5

func refresh_clock(delta: float) -> void:
	phase_notice = maxf(phase_notice - delta, 0.0)
	var minutes := floori(clock.hour * 60.0)
	var phase := "黑夜" if clock.is_night() else "白天"
	if phase_notice > 0.0:
		phase = "暮鼓 · 入夜" if clock.is_night() else "晨钟 · 天明"
	var text := "%02d:%02d  %s" % [floori(clock.hour), minutes % 60, phase]
	if clock_label.text != text:
		clock_label.text = text

func point_light(at: Vector3, color: Color, energy: float, distance: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color=color
	light.light_energy=energy
	light.omni_range=distance
	light.omni_attenuation=1.35
	light.position=at
	add_child(light)
	return light

func make_hud() -> void:
	Interaction.bind("field_guide",KEY_F1,JOY_BUTTON_START)
	var hud:=CanvasLayer.new()
	add_child(hud)
	var font:=SystemFont.new()
	font.font_names=PackedStringArray(["Noto Sans CJK SC","Microsoft YaHei","PingFang SC","Heiti SC"])
	font.fallbacks=[preload("res://assets/type/traveller.otf")]
	for label: Label in [journal,controls,prompt,clock_label,echo_caption]:
		label.add_theme_font_override("font",font)
		label.add_theme_color_override("font_color",Color("#ece2cc"))
		label.add_theme_color_override("font_outline_color",Color("#171c20"))
		label.add_theme_constant_override("outline_size",7)
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		hud.add_child(label)
	clock_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	clock_label.offset_left = -232
	clock_label.offset_right = -24
	clock_label.offset_top = 18
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_label.add_theme_font_size_override("font_size", 21)
	echo_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	echo_caption.offset_top=-205
	echo_caption.offset_bottom=-142
	echo_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	echo_caption.add_theme_font_size_override("font_size",23)
	journal.position=Vector2(24,18)
	journal.add_theme_font_size_override("font_size",24)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	controls.offset_left=24
	controls.offset_top=-36
	refresh_controls()
	controls.add_theme_font_size_override("font_size",16)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	prompt.offset_top=-125
	prompt.offset_bottom=-76
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size",23)
	field_guide=preload("res://scripts/interaction_hud.gd").new()
	hud.add_child(field_guide)
	field_guide.setup(self)

func refresh_controls() -> void:
	if using_gamepad:
		controls.text = "左摇杆 移动    右摇杆 镜头    LB 跑    RB 换肩    A 跳    X 调查    View 重置"
	else:
		controls.text = "WASD 移动    Shift 跑    Q 换肩    Space 跳    E 调查    R 重置    Esc 释放鼠标"

func set_using_gamepad(active: bool) -> void:
	if using_gamepad != active:
		using_gamepad = active
		refresh_controls()

func on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected and Input.get_connected_joypads().is_empty():
		set_using_gamepad(false)

func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		var left: bool = event.is_action_pressed("turn_hill")
		var right: bool = event.is_action_pressed("turn_bridge")
		if (left or right) and exploration.rite.available(self) and choose_target()=="ring":
			exploration.rite.turn(left,true)
	if event is InputEventJoypadButton and event.pressed:
		set_using_gamepad(true)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.24:
		set_using_gamepad(true)
	elif event is InputEventKey and event.pressed:
		set_using_gamepad(false)
	elif event is InputEventMouseButton and event.pressed:
		set_using_gamepad(false)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.relative.length_squared() >= 1.0:
			set_using_gamepad(false)

func facts() -> Dictionary:
	var rite=exploration.rite
	return {"arrived":arrived,"clues":quest.ready(found),"lamp":ritual_done,"release":rite.released(),
		"token":rite.stage==rite.Stage.TAKEN,"ferry":rite.visited,"drum":inner.armed,
		"rub":not inner.imprint.is_empty(),"rope":inner.age>=0.}

func refresh_journal() -> void:
	var progress:=facts()
	# An optional detour remains a hint only until the player starts the next ritual.
	if progress.drum:progress.ferry=true
	journal.text="归灯镇\n"+quest.objective(progress)
	if arrived and not ritual_done:
		journal.text+="  %d/%d"%[quest.tally(found),quest.required_items.size()]
	if not exploration.rite.released():
		for key in quest.items:
			if found.has(key):journal.text+="\n"+quest.items[key].note
	if not inner.memory.is_empty():
		journal.text+="\n信背 · "+cues.line("memory",inner.memory)

func visible_from_player(at: Vector3) -> bool:
	var origin: Vector3=player.global_position+Vector3.UP*player.model.settings.interaction_height
	if origin.distance_to(at)>2.0:
		return false
	var ray:=PhysicsRayQueryParameters3D.create(origin,at,1)
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or hit.position.distance_to(at)<.12

func can_inspect(id:String,at:Vector3)->bool:
	return player.looking_at_item(at,id==target) and visible_from_player(at)

func choose_target() -> String:
	return candidate().selected

func in_guest_room()->bool:
	return survival!=null and survival.room!=null and survival.room.inside

func candidate() -> Interaction:
	var choice:=Interaction.new()
	var button := "X  " if using_gamepad else "E  "
	if $Valley/NorthLake.boat_node.offer(self,choice,button):return choice
	if survival and survival.room:
		survival.room.offer(self,choice,button)
		if in_guest_room():return choice
	var action:String=inner.target(self)
	if action!="":choice.offer(action,button+inner.ACTIONS[action],40)
	for key:String in item_nodes:
		if found.has(key):continue
		var at:Vector3=item_nodes[key].global_position+Vector3.UP*.09
		var distance:=player.global_position.distance_to(at)
		if distance<2. and can_inspect(key,at):
			choice.offer(key,button+"调查"+ITEMS[key],10,distance)
	var hook:=anchors.point("bridge.hook")
	var rite=exploration.rite
	if rite.stage==rite.Stage.RELEASED and visible_from_player(rite.drop):
		choice.offer("token",button+"拾取渡牌",30)
	if player.global_position.distance_to(hook-Vector3.UP*2.65)<1.6 and visible_from_player(hook-Vector3.UP*1.1):
		if not ritual_done:
			choice.offer("hook",button+"挂灯" if quest.can_start("lamp",facts()) else "找到客栈和后院的必要线索后再回来",20)
		elif rite.stage==rite.Stage.READY:
			var facing:="山路" if rite.hill else "桥面"
			var hint:=("十字键 " if using_gamepad else "")+"← 山路　→ 桥面　灯朝"+facing+"　"+button+"摇铃"
			if not clock.is_night():hint="等暮鼓声落，再摇铃"
			elif not rite.available(self):hint="等声音散去…"
			choice.offer("ring",hint,20)
	dwellings.offer(self,choice,button)
	if residents:residents.offer(choice,button)
	return choice

func request_interaction(id:String) -> bool:
	if id=="" or id!=choose_target() or inner.age>=0.:return false
	if residents and id.begins_with(residents.PREFIX):return residents.talk(id)
	if id.begins_with("boat/"):return $Valley/NorthLake.boat_node.use(player,id)
	if id.begins_with("fourth/"):return survival.room.use(self,id)
	if id.begins_with("home/"):return dwellings.use(self,id)
	var before:=facts()
	interact(id)
	if id=="ring":return exploration.rite.active()
	if ITEMS.has(id):return found.has(id)
	return before!=facts()

func interact(key: String) -> void:
	if inner.age>=0.:return
	if key=="ring":
		exploration.rite.ring(self)
		return
	if key=="token":
		exploration.rite.collect(self)
		return
	if key in inner.ACTIONS:
		inner.interact(self,key)
		return
	if ITEMS.has(key) and not found.has(key):
		var item: Node3D = item_nodes[key]
		soundscape.play_prop(item.global_position, cues.stream(quest.items[key].sound), -9.)
		found[key] = true
		item.hide()
		if key=="ledger":
			score.cue("inn_ledger")
			echo_time=0.
			var line=cues.line("ledger","again" if cycle>0 else "")
			if not passage.previous(self).is_empty():line+="　"+passage.account(self)
			captions.show("ledger",line,30)
	elif key=="hook" and quest.can_start("lamp",facts()) and not ritual_done:
		mount_lamp()
		score.cue("bridge_hook")
		soundscape.play_prop(hanging_lantern.global_position, AUDIO.HANG, -8.)
	elif key == "hook" and not ritual_done:
		soundscape.play_feedback(AUDIO.BLOCKED)
	refresh_journal()

# Independent of clock phase. The sound is diegetic, no daytime ghost is spawned.
func advance_echo(delta:float):
	if echo_time<0:return
	echo_time+=delta
	var beats:Array=cues.beats.ledger
	while echoes<2 and echo_time>=beats[echoes]:
		threshold.pitch_scale=.72+.13*echoes
		cues.play(threshold,"wood",echoes)
		echoes+=1
	if echo_time>beats[0]:
		captions.show("ledger",cues.line("threshold"),30)
		var pulse=absf(echo_time-beats[0])<.22 or absf(echo_time-beats[1])<.28
		desk_light.light_energy=.09 if pulse else 1.1
		player.unease=pulse
	if echo_time>beats[2]:
		captions.clear("ledger")
		player.unease=false
		desk_light.light_energy=1.1
		echo_time=-1.

func _physics_process(delta: float) -> void:
	ambience_driver.advance(delta,sky.effective_rain)
	inner.advance(self,delta)
	for region in regions.values():region.refresh()
	$Valley.phase="released" if exploration.rite.released() else ("town" if arrived else "approach")
	dwellings.stream(self)
	if not player.vessel and dwellings.inside==0 and not in_guest_room():$Valley.check_bounds(player)
	if not arrived and regions.entry.contains(player.global_position):
		arrived = true
		if cycle==0:score.cue("gate_path")
		refresh_journal()
	advance_time(delta)
	episodes.advance(delta)
	exploration.advance(self,delta)
	refresh_clock(delta)
	update_hillside_lighting()
	discovery.advance(self,delta)
	dwellings.departures.advance(self,delta)
	wildlife.advance(delta)
	if arrival_air:arrival_air.advance(self)
	if horror_audio:horror_audio.advance(self,delta)
	soundscape.mixer.advance(player.global_position + Vector3.UP * 1.4, float(not clock.is_night()), delta, float(dwellings.inside!=0 or in_guest_room()))
	if survival and survival.advance(self,delta):
		survival.perish(self)
		return
	var choice:=candidate()
	target=choice.selected
	prompt.text=choice.hint
	if Input.is_action_just_pressed("interact"):request_interaction(target)
	if not has_meta("campaign") and not has_meta("director_session") and Input.is_action_just_pressed("restart"):
		get_tree().set_meta("town_reset_cue", true)
		get_tree().reload_current_scene()

func set_art_view(index:int):
	weather.debug(index)

func _unhandled_input(event: InputEvent) -> void:
	if player.xr and (event.is_action_pressed("draw_sigil") or event.is_action_pressed("listen_bell")):
		# OpenXR controller actions are routed by PCVR, not desktop joypad events.
		if not player.xr.simulated or not event is InputEventKey:return
	if survival and survival.skills and event.is_action_pressed("draw_sigil"):
		survival.skills.open_paper(self,event is InputEventJoypadButton)
		get_viewport().set_input_as_handled()
		return
	if survival and survival.skills and event.is_action_pressed("listen_bell"):
		if survival.skills.ring(self):get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F8:
		set_art_view((weather.mode+1)%9)
		print("Art view ", ["Beauty","Base","Roughness","Wetness","Moss","Contact","Material","Part","Normal"][weather.mode])
	if event is InputEventKey and event.is_action_pressed("ui_cancel"):
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func mount_lamp():
	hanging_lantern=LANTERN.instantiate()
	hanging_lantern.transform=global_transform.affine_inverse()*anchors.frame("bridge.hook")
	add_child(hanging_lantern)
	lantern_prop.bind(hanging_lantern)
	hook_light=point_light(hanging_lantern.position-Vector3.UP*.22,Color("#ffd082"),2.15,5.3)
	ritual_done=true
	exploration.rite.mount(self,exploration.bridge)
	exploration.rite.turn(false)

func save_game(path:String) -> Error:
	if has_meta("director_session"):return ERR_UNAUTHORIZED
	return preload("res://story/save.gd").write(self,path)

func load_game(path:String) -> bool:
	if has_meta("director_session"):return false
	var ok=preload("res://story/save.gd").read(self,path)
	if ok:score.reset()
	return ok

func advance_time(delta:float):
	if inner.age<0. and (arrived or clock.hour < 17.5 or clock.is_night()):
		clock.advance(delta*arrival_air.pace(self) if arrival_air else delta)

func discovery_reserved() -> bool:
	return survival!=null and survival.room!=null and survival.room.reserved(self)

func ledger_whisper() -> String:
	return "客栈里，有人在翻账。"

func opening_whisper() -> String:
	return "又是这封信。折痕一点没变。" if cycle>0 else "信上只叫我住一宿。镇里还有客栈开着吗？"

func discovery_offers(audio):
	if dwellings.inside!=0:return
	if not arrived:
		audio.offer(self,"letter_open","pages",$Valley.point(101.,2.24,1.35),9.,opening_whisper())
		if audio.heard.has("letter_open"):
			audio.offer(self,"letter_echo","pages",$Valley.point(43.,2.24,1.35),8.,"信明明收起来了。前面是谁在拆信？")
		if arrival_air:arrival_air.listen(self,audio)
		return
	if found.is_empty() and cycle==0:
		audio.offer(self,"arrival","leaffall",walk.to_global(walk.TREE_BASE)+Vector3.UP,10.,"老槐树上的纸条，响得像有人在翻书。")
	if not found.has("ledger"):
		audio.offer(self,"book","pages",item_nodes.ledger.global_position,9.,ledger_whisper(),30.)
	elif not found.has("letter"):
		audio.offer(self,"yard","pages",item_nodes.letter.global_position,6.,"后院也响了一声。",26.)

func allow_anomalies() -> bool:
	return true

# Only replace the two upper panels over the west bay at runtime.
func install_inn_stair():
	var frame=$Town/Architecture
	# Move only the original crate clear of the stair approach. Respect editor overrides.
	var crate=$Town/Props/crate
	if crate.position.is_equal_approx(Vector3(-4.65,0,-4.55)):
		crate.position.x=-2.25
	for tile in ["floor_3m12","floor_3m14"]:
		var panel=frame.get_node(tile)
		panel.get_node("Visual").hide()
		panel.get_node("WorldCollision/CollisionShape3D").disabled=true
	var flight=preload("res://addons/building_interiors/loft.gd").new()
	frame.add_child(flight)
	flight.transform=Transform3D(Basis(Vector3.UP,PI),Vector3(-4.5,0,-4))
	var timber=preload("res://scenes/interiors/painted_room.gd").new()
	flight.build(timber,3.,6.)
	preload("res://scenes/interiors/inn_bays.gd").build(flight,timber)
	var surface=MeshInstance3D.new()
	surface.mesh=timber.finish()
	flight.add_child(surface)
