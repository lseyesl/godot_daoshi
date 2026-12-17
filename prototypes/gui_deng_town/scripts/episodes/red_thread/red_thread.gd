extends "res://scripts/town.gd"
func _ready():
	super._ready()
	var h=dwellings.homes[9]
	player.spawn=h.to_global(Vector3(h.entry,.28,1.64))
	player.reset_at(player.spawn)
	player.orbit_yaw=h.global_rotation.y+PI
	player.orbit_pitch=-.23
	player.model.rotation.y=player.orbit_yaw-PI
	player.update_camera()
	prepare()

const Tones=preload("res://scripts/red_sounds.gd")
var cord=preload("res://scripts/red_cord.gd").new()
var stage:=0
var bits:=0
var touched:=0
var time:=0.
var dwell:=0.
var reveal:=0.
var saw:=false
var echo:Node3D
var loom:AudioStreamPlayer3D
var knock:AudioStreamPlayer3D
var bell:AudioStreamPlayer3D
var last_room:=0
var line_time:=0.
var beat:=0.
var reveal_delay:=0.
var reveal_room:=0
var reveal_text:=""

var lights={}
var eye_height:float

func after_reveal(room:int,seconds:float,text:String):
	reveal_room=room
	reveal_delay=seconds
	reveal_text=text

func update_reveal(delta:float):
	if reveal_delay<=0.:return
	if dwellings.inside!=reveal_room:
		reveal_delay=0.
		return
	reveal_delay-=delta
	if reveal_delay<=0.:say(reveal_text)


func prepare():
	episodes.configure([])
	field_guide.show_lantern_controls=false
	player.model.settings=player.model.settings.duplicate()
	eye_height=player.model.settings.camera_height
	player.orbit_yaw+=.16
	add_child(cord)
	clock.hour=17.62
	clock.cycle_seconds=1800.
	journal.hide()
	clock_label.hide()
	var h=dwellings.homes[22]
	loom=AUDIO.emitter(h,"Shuttle",Vector3(h.width*.5-.76,1.34,h.depth-.81),16.,4.)
	loom.stream=Tones.cue("loom")
	knock=AUDIO.emitter(h,"AtTheWindow",Vector3(-h.width*.5,1.5,h.depth*.5),7.,2.5)
	knock.stream=Tones.cue("knock")
	bell=AUDIO.emitter(dwellings.homes[10],"SwaddledBell",Vector3(1.,1.45,3.6),9.,2.)
	bell.stream=Tones.cue("bell")
	bell.volume_db=-6.
	for id in [9,22,10,12]:
		var house=dwellings.homes[id]
		var lamp=OmniLight3D.new()
		house.add_child(lamp)
		lamp.position=Vector3(house.entry,1.6,-.6)
		lamp.omni_range=2.6
		lamp.light_color=Color("ff8155")
		lights[id]=lamp
	refresh_journal()

func set_apparitions_night(_night:bool):
	# This telling of the night has just one apparition.
	exploration.phase(self,false)

func advance_time(delta:float):
	if stage<1:return
	if clock.hour<23.85:clock.advance(delta*(.33 if clock.is_night() else 1.))

func refresh_journal():
	var lines=["红线"]
	if stage==0:lines.append("药铺里，有一格抽屉合不上。")
	if stage>=1:lines.append("桃儿高热，赊药一包。押物：长命缕。")
	if stage>=2:lines.append("织机空着。两根断线，一根沾棉，一根带浆。")
	if saw:lines.append("窗纸后面，有个女人。")
	if touched&1 and not bits&1:lines.append("铃上绣着一个桃字。灯下，线结越收越紧。")
	if bits&1:lines.append("灯一灭，铃舌里的棉絮就落下了。")
	if touched&2 and not bits&2:lines.append("布样上的小手印，像是在推窗。")
	if bits&2:lines.append("风把半幅襁褓吹了下来。")
	if stage==3:lines.append("两截线恰能接上。织架上还缺最后一针。")
	if stage>=4:lines.append("针脚里绣着「以母寿，续儿命」。")
	if stage>=4:lines.append("襁褓里包的，竟是我进门时踩过的药方。")
	if stage>=5:lines.append("账上新添了一行：送药人，沈照。")
	journal.text="\n".join(lines)

func candidate()->Interaction:
	var choice=Interaction.new()
	var key="X  " if using_gamepad else "E  "
	dwellings.offer(self,choice,key)
	if choice.selected.ends_with("/trace"):
		var id=dwellings.inside
		if id==9 and stage==4:choice.hint=key+"解开死结"
		if id==22 and stage==1 and not clock.is_night():choice.hint=key+"倚机候暮"
		if id==22 and stage==3:choice.hint=key+"续上断线"
	return choice

func say(text:String):
	captions.show("thread",text,16)
	line_time=5.5

func request_interaction(id:String)->bool:
	if id=="" or id!=choose_target():return false
	var lot=int(id.get_slice("/",1))
	var action=id.get_slice("/",2)
	if not dwellings.use(self,id):return false
	var h=dwellings.homes[lot]
	if action=="trace" and lot in [9,22,10,12]:
		captions.clear("resident")
		dwellings.reading=0
		match lot:
			9:
				if stage==0:
					stage=1
					say("桃儿高热，赊药一包。押物：长命缕。")
				elif stage==4:
					stage=5
					captions.clear("thread")
					after_reveal(9,1.4,"账上新添了一行：送药人，沈照。")
					loom.position=loom.get_parent().to_local(player.global_position)
					loom.play()
					beat=3.5
				elif stage==5 and reveal_delay<=0.:say("这线……是从我袖子里出来的。")
				elif stage!=5:say("这一头拴着药屉。另一头呢？")
			22:
				if stage==1:
					if not clock.is_night():clock.advance((18.02-clock.hour)*clock.cycle_seconds/24.)
					stage=2
					say("两根断线。一根沾着棉絮，一根带着浆。")
					show_woman()
				elif stage==3:
					stage=4
					loom.position=Vector3(h.width*.5-.76,1.34,h.depth-.81)
					loom.play()
					beat=3.5
					say("针脚里绣着一行字……以母寿，续儿命。")
					after_reveal(22,3.25,"这半枚朱印……是我进门时踩过的药方。")
				elif stage==2:
					if not saw and clock.is_night():show_woman()
					say("梭子还在发热。")
				elif stage==4:
					if reveal_delay<=0.:say("半枚朱印。那张药方怎么会在这里？")
				else:say("织架上只剩一处空针。")
			10:
				touched|=1
				say("摇篮空了。铃声还在门外。" if bits&1 else "桃儿的铃，塞着棉絮。灯越亮，线就绞得越紧。")
			12:
				touched|=2
				say("只剩几根断经。" if bits&2 else "布样上有一双小手印，像是在推窗。")
	if stage==2:
		if action in ["trace","lamp"] and lot==10 and touched&1 and not bits&1 and not h.content.flame.visible:
			bits|=1
			bell.play()
			say("棉絮落了。铃里藏着半截红线。")
		if action in ["trace","window"] and lot==12 and touched&2 and not bits&2 and h.vented:
			bits|=2
			cord.drift=0.
			wind_at(h)
			say("窗外没有风。半幅襁褓却飘到了手上。")
		if bits==3:
			stage=3
	if lot==22 and action=="window":dismiss()
	if id=="home/22/trace" and stage==2 and is_instance_valid(echo):knock.play()
	refresh_journal()
	return true

func wind_at(h):
	var s=AUDIO.emitter(h,"LooseSilk",h.sash.position,7.,2.)
	s.stream=preload("res://assets/foley/letter.ogg")
	s.finished.connect(s.queue_free)
	s.play()

func show_woman():
	if is_instance_valid(echo) or not clock.is_night():return
	var h=dwellings.homes[22]
	var source=actors.actor("PaperArtisan")
	echo=preload("res://scripts/apparition.gd").new()
	echo.name="BehindPaper"
	echo.position=Vector3(-h.width*.5-.4,.31,h.depth*.5)
	echo.rotation.y=PI*.5
	echo.tint=Color("80a89a")
	echo.glow=.23
	var figure=Node3D.new()
	figure.name="Figure"
	echo.add_child(figure)
	var model=preload("res://addons/character_system/visual.gd").new()
	model.name="Model"
	model.profile=source.visual.profile
	figure.add_child(model)
	h.add_child(echo)
	echo.apply_visibility(true)
	echo.set_manifestation(0.)
	model.play_action("appear",.15,.24,true)
	h.sash.hide()
	var frame=preload("res://scenes/parts/joinery/timber.gd").new()
	for y in [1.09,1.99]:frame.box(Vector3(.41,y-.25,0),Vector3(.07,.04,1.19),"321f18")
	for z in [-.42,-.19,.19,.42]:frame.box(Vector3(.41,1.3,z),Vector3(.07,1.22,.035),"35211c")
	var grid=MeshInstance3D.new()
	grid.mesh=frame.finish()
	echo.add_child(grid)
	grid.rotation.y=-PI*.5
	var cold=OmniLight3D.new()
	cold.position=Vector3(0,1.55,.59)
	cold.light_color=Color("7ea89d")
	cold.light_energy=.4
	cold.omni_range=1.9
	echo.add_child(cold)
	reveal=0.
	dwell=0.

func dismiss():
	if is_instance_valid(echo):
		echo.hide()
		echo.queue_free()
		echo=null
		dwellings.homes[22].sash.show()

func advance_window(delta):
	if not is_instance_valid(echo):return
	if dwellings.inside!=22 or not clock.is_night():
		dismiss()
		return
	reveal+=delta
	var camera=player.camera
	var face=echo.global_position+Vector3.UP*1.42
	var seen=camera.is_position_in_frustum(face) and camera.global_basis.z.dot(camera.global_position.direction_to(face))<-.77
	if seen and reveal>.38:
		dwell+=delta
		if dwell>.42 and not saw:
			saw=true
			refresh_journal()
	if dwell>2.8 or (dwell>.42 and not seen) or player.global_position.distance_to(face)<1.92:
		dismiss()
		return
	echo.set_manifestation(smoothstep(.38,1.02,reveal)*(1.-smoothstep(2.35,2.8,dwell)))

func _physics_process(delta:float):
	super._physics_process(delta)
	if not is_inside_tree():return # Restart has detached the old house and character.
	# Door lintels and low projecting eaves are outside the shell collision.
	if not dwellings.inside:
		for house in dwellings.near_homes:
			var local=house.to_local(player.global_position)
			if absf(local.x)<house.width*.5+.65 and local.z<0. and local.z> -2.4:
				player.reach=minf(player.reach,1.4+.42*maxf(0.,-local.z-1.))
	# Give the wrist space in the shoulder framing without taking over the orbit.
	var height=eye_height-.33 if stage==5 and dwellings.inside==9 else eye_height
	player.model.settings.camera_height=move_toward(player.model.settings.camera_height,height,.45*delta)
	if not cord.wrist:cord.build(self)
	time+=delta
	advance_window(delta)
	update_reveal(delta)
	# Leave the lower frame clear for the wrist and drawer.
	var final_frame=stage==5 and dwellings.inside==9
	var edge=0. if final_frame else 1.
	if echo_caption.anchor_top!=edge:
		echo_caption.anchor_top=edge
		echo_caption.anchor_bottom=edge
		echo_caption.offset_top=64 if final_frame else -205
		echo_caption.offset_bottom=127 if final_frame else -142
	if line_time>0.:
		line_time-=delta
		if line_time<=0:captions.clear("thread")
	if beat>0.:
		beat-=delta
		if beat<=0:loom.stop()
	var inside=dwellings.inside
	if last_room>0 and inside!=last_room:captions.clear("thread")
	if stage==1:
		if inside==22:
			if loom.playing:loom.stop()
		elif not loom.playing:loom.play()
	if stage==2 and not bits&1 and inside==10 and last_room!=10:bell.play()
	last_room=inside
	cord.display(stage,bits)
	cord.animate(self,time,loom.playing)
	for id in lights:
		lights[id].visible=cord.ends[id][2].visible
		lights[id].light_energy=.72+.14*sin(time*2.4+id)

func save_game(path:String)->Error:
	state.run.thread=[stage,bits,touched,saw]
	return super.save_game(path)

func load_game(path:String)->bool:
	if has_meta("director_session"):return false
	var snapshot=preload("res://addons/story_runtime/state.gd").new()
	if not snapshot.load_game(path):return false
	var data=snapshot.run.get("thread")
	if not data is Array or data.size()!=4 or not data[3] is bool:return false
	for i in 3:
		if not data[i] is int or data[i]<0 or data[i]>(5 if i==0 else 3):return false
	if (data[0]>=3)!=(data[1]==3) or (data[1]&data[2])!=data[1]:return false
	if data[0]<2 and (data[1]!=0 or data[3]):return false
	if not super.load_game(path):return false
	dismiss()
	loom.stop()
	knock.stop()
	bell.stop()
	beat=0.
	reveal_delay=0.
	cord.reset_effects()
	line_time=0.
	captions.clear("thread")
	stage=data[0]
	bits=data[1]
	touched=data[2]
	saw=data[3]
	loom.position=Vector3(dwellings.homes[22].width*.5-.76,1.34,dwellings.homes[22].depth-.81)
	refresh_journal()
	return true

func discovery_reserved() -> bool:
	return stage==1 or beat>0. or reveal_delay>0. or is_instance_valid(echo) or knock.playing or bell.playing

func discovery_offers(audio):
	if stage!=0:return
	var house=dwellings.homes[9]
	if house.content:
		audio.offer(self,"medicine","drawer",house.to_global(house.content.trace),8.,"药铺里，什么东西滑出来了。",23.)

func allow_anomalies() -> bool:
	return false
