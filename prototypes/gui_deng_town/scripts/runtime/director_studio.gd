extends "res://addons/director_system/studio.gd"

var fire_preview
var appearance
func prepare_stage():
	stage.capture_mouse=false

func stage_ready():
	super.stage_ready()
	subject=stage.player
	view=stage.player.camera
	figure=stage.player.model
	appearance=preload("fire_appearance.gd").new()
	appearance.bind(figure)
	appearance.advance(int(fire_preview.value),3.)
	mixer=stage.player.animation
	var rigs=figure.find_children("*","Skeleton3D",true,false)
	if rigs:rig=rigs[0]
	eye_height=stage.player.model.settings.interaction_height+.12
	camera_mode(2)
	rain=preload("res://addons/weather_system/weather.gd").new()
	rain.listener_path=NodePath("../Player")
	stage.add_child(rain)
	stage.sky.weather_path=stage.sky.get_path_to(rain)
	levels.clear()
	for z in stage.soundscape.mixer.zones:levels[z]=Vector2(z.day_db,z.night_db)
	fields.hour.set_value_no_signal(stage.clock.hour)
	fields.rain.set_value_no_signal(0.)
	fields.fog.set_value_no_signal(stage.town_environment.fog_density)
	fields.light.set_value_no_signal(1.)
	fields.sound.set_value_no_signal(0.)
	register_actor("沈照",subject)
	register_actor("掌柜",stage.innkeeper)
	for ghost in stage.apparitions.get_children():
		if ghost.has_method("apply_visibility"):register_actor(str(ghost.name),ghost)
	for group in stage.wildlife.habitats:register_actor(str(group.name),group)
	place_beat()

var rain
var base_light:=0.
var graded_light:=-1.
var levels={}

func apply_control(key,value):
	match key:
		"hour":
			stage.clock.hour=value
			stage.set_apparitions_night(stage.clock.is_night())
			stage.refresh_clock(0.)
		"rain":
			rain.target_rain=value
			rain.intensity=value
		"sound":
			for z in levels:
				z.day_db=levels[z].x+value
				z.night_db=levels[z].y+value
			rain.volume_db=clampf(-7.+value,-60.,0.)
	stage.update_hillside_lighting()
	grade()

func grade():
	if overrides.has("fog"):stage.town_environment.fog_density=overrides.fog
	if overrides.has("light"):
		if not is_equal_approx(stage.sky_light.light_energy,graded_light):base_light=stage.sky_light.light_energy
		graded_light=base_light*overrides.light
		stage.sky_light.light_energy=graded_light

func _physics_process(_dt):
	super._physics_process(_dt)
	if stage and appearance:appearance.advance(int(fire_preview.value),_dt)
	if not stage:return
	if overrides.has("hour"):stage.clock.hour=overrides.hour
	grade()

func event(key):
	if key=="flash":stage.sky.strike()

func apply_mark(id):
	super.apply_mark(id)
	var actor=actors[id]
	if actor.has_method("apply_visibility"):
		actor.apply_visibility(directions[id].shown)
		actor.figure.transform=actor.initial_transform

func perform(actor,action):
	var release=action=="release"
	if actor==subject:
		actor.set_physics_process(release and mode!=0)
		if release:actor.idle()
		else:actor.model.play_action("idle" if action=="hold" else action,0.,1.,true)
	elif actor.has_method("apply_visibility"):
		if release:
			actor.night_active=not stage.clock.is_night()
			actor.set_night_active(stage.clock.is_night())
		elif actor.visual:actor.visual.play_action("idle" if action=="hold" else action,0.,1.,true)
	elif actor.has_method("respond"):
		actor.behavior=action if action in ["rest","guide"] else ""
		actor.respond(action if action in ["watch","scatter","freeze"] else "")

const LOCATIONS=["res://scenes/main.tscn","res://scenes/one_night.tscn","res://scenes/red_thread.tscn"]
const BEATS=["归灯镇 · 山口","住一宿 · 进店","住一宿 · 暮鼓迎客","借伞 · 伞架","借伞 · 树下候暮","借伞 · 门前应声","红线 · 药屉","红线 · 织架窗影","红线 · 续上断线"]
var seed_field
var beat_index:=0
var beat_picker=OptionButton.new()

func build_tools():
	super.build_tools()
	var box=sections.get_child(0)
	for title in BEATS:beat_picker.add_item(title)
	box.add_child(beat_picker)
	button(box,"装载选定阶段",func():select_beat(beat_picker.selected))
	button(box,"触发现场事件",cue_beat)
	seed_field=number(box,"重置种子",1,999999,1,session_seed,func(x):session_seed=int(x))
	fire_preview=number(box,"阳火外观",0,3,1,3,func(_v):pass)

func select_beat(index):
	seed_field.set_value_no_signal(session_seed)
	beat_index=index
	beat_picker.select(index)
	location=load(LOCATIONS[0 if index==0 else (2 if index>=6 else 1)])
	reset_stage()

func place_beat():
	var point=subject.global_position
	match beat_index:
		1,2,3:
			point=Vector3(1.55,.04,-6.8)
			if beat_index==2:
				for item in ["ledger","letter","old_lantern"]:stage.interact(item)
				set_control("hour",18.1)
		4,5:
			stage.umbrella.use("umbrella/take")
			point=Vector3(-6.,.45,6.) if beat_index==4 else Vector3(-5.65,-.07,1.95)
			if beat_index==5:
				stage.state.run.umbrella_night=true
				set_control("hour",20.)
		6,7,8:
			var home=stage.dwellings.homes[9 if beat_index==6 else 22]
			stage.dwellings.resources[stage.dwellings.ROOM]=load(stage.dwellings.ROOM)
			point=home.to_global(Vector3(home.width*.5-1.38,.12,home.depth-1.55))
			subject.orbit_yaw=home.global_rotation.y+PI+(.41 if beat_index==6 else .68)
			subject.model.rotation.y=subject.orbit_yaw+PI
			stage.stage={6:0,7:1,8:3}[beat_index]
			if beat_index==8:
				stage.bits=3
				stage.touched=3
			if beat_index!=6:set_control("hour",20.)
			stage.refresh_journal()
	if beat_index!=0:
		stage.arrived=true
		subject.reset_at(point)
		if beat_index>=6:stage.dwellings.advance(stage)
		subject.update_camera()
		update_lens()

func cue_beat():
	match beat_index:
		0:stage.sky.strike()
		1:stage.interact("ledger")
		2:
			if not stage.encounter.active:stage.begin_greeting()
		3:stage.umbrella.use("umbrella/take")
		4:
			stage.umbrella.use("umbrella/dusk")
			set_control("hour",18.05)
		5:stage.umbrella.knock(0)
		6,7,8:
			var lot=9 if beat_index==6 else 22
			if not stage.request_interaction("home/%d/trace"%lot):
				status.text="请返回痕迹旁或重置现场"
				return
	status.text="已触发   ·   "+BEATS[beat_index]

func scene_id():return beat_index
func restore_scene(id):select_beat(clampi(id,0,BEATS.size()-1))

func performance_tools():
	super.performance_tools()
	gesture_bank.merge({
		"侧耳倾听":{"Head":Vector3(3,-26,-7),"Chest":Vector3(0,-6,0)},
		"回望":{"Head":Vector3(1,-53,-3),"Neck":Vector3(0,-15,0),"Chest":Vector3(0,-24,0)},
		"护腰戒备":{"UpperArm.R":Vector3(-8,0,-6),"Forearm.R":Vector3(-48,15,36),"Hand.R":Vector3(0,16,8)},
		"受惊后缩":{"Head":Vector3(-7,0,0),"Chest":Vector3(-9,0,0),"Forearm.L":Vector3(-22,0,0)}
	})
	performance.bank={"石板脚步":preload("res://assets/foley/stone-step-2.ogg"),"衣料":preload("res://assets/foley/gear.ogg"),"掌柜":preload("res://assets/foley/innkeeper.ogg"),"暮鼓":preload("res://assets/time/evening-drum.wav"),"晨钟":preload("res://assets/time/morning-bell.wav")}
	performance.onset={"石板脚步":.103,"暮鼓":.059,"衣料":.004}
