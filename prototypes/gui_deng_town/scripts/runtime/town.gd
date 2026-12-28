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
const Setup=preload("town_setup.gd")
var display=preload("town_display.gd").new()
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
var visual_budget=preload("town_visibility.gd").new()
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
	var quarter=Setup.build(self)
	preload("res://scripts/world/inscriptions.gd").dress(self)
	ambience_driver.install_lights(self)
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
	display.install(self)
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
	if arrival_air:player.begin_return(true)
	if capture_mouse and DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func update_hillside_lighting() -> void:
	ambience_driver.update_lighting(self)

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
	display.update_clock(clock_label, clock, phase_notice > 0.)

func point_light(at: Vector3, color: Color, energy: float, distance: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color=color
	light.light_energy=energy
	light.omni_range=distance
	light.omni_attenuation=1.35
	light.position=at
	add_child(light)
	return light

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
	for key in regions:regions[key].refresh()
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
	if prompt.text!=choice.hint:prompt.text=choice.hint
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
	if not arrival_air or player.breath_left<=0.:
		return "又是这封信。折痕一点没变。" if cycle>0 else "信上只叫我住一宿。镇里还有客栈开着吗？"
	if cycle>0:return "又是这封信……手还在抖，连折痕都没变。"
	return "喘口气……信上只叫我住一宿。镇里还有客栈开着吗？"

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
