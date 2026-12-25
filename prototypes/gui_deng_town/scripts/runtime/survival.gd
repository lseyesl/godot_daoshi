extends RefCounted
const Fires=preload("res://addons/player_survival/fires.gd")
const Keys=preload("res://addons/story_runtime/interaction.gd")
const Calls={"gate":"门外的脚步","tree":"槐上的纸响","ghost":"亡魂的召唤"}
const Room=preload("res://scripts/episodes/fourth_room/room.gd")
var skills
var room
var appearance=preload("fire_appearance.gd").new()
var fires=Fires.new()
var refuge=preload("fire_refuge.gd").new()
var shadow=preload("fire_shadow.gd").new()
var fx=preload("fire_feedback.gd").new()
var message:=""
var keeper_pose := ""
var message_duration := 3.
var remaining:=0.
var hint:=""
var released:=false

func bind(town):
	Keys.bind("answer_echo",KEY_F,JOY_BUTTON_Y)
	Keys.bind("recall_fire",KEY_H,JOY_BUTTON_DPAD_DOWN)
	Keys.bind("burn_ward",KEY_G,JOY_BUTTON_DPAD_UP)
	refuge.bind(town)
	fx.bind(town.soundscape,town.player.model)
	fires.enabled=ProjectSettings.get_setting("guideng/survival/enabled",true)

	if fires.enabled:
		appearance.bind(town.player.model)
		room=Room.new()
		room.bind(town)

func tell(text:String, pose := "", seconds := 3.):
	keeper_pose = pose
	message=text
	message_duration=seconds
	remaining=seconds

func call_at(town)->String:
	var p=town.player
	var pos:Vector3=p.global_position
	if town.extra_step.ZONE.has_point(town.walk.to_local(pos)):
		return "gate"
	var tree:Vector3=town.walk.to_global(town.walk.TREE_BASE)
	if pos.distance_to(tree)<5. and shadow.clear_path(p,pos,tree.move_toward(pos,1.1)):
		return "tree"
	for ghost in town.apparitions.get_children()+[town.innkeeper]:
		if not ghost.night_active or not ghost.figure.is_visible_in_tree():continue
		var point:Vector3=ghost.figure.global_position
		if point.distance_to(pos)<5. and shadow.clear_path(p,pos,point):
			return "ghost"
	return ""

func blocked(town)->bool:
	return (town.has_meta("campaign") and (town.encounter.active or town.exchange.active or town.pending_exchange or town.umbrella.beat!=town.umbrella.Beat.IDLE)) or town.inner.age>=0. or town.inner.lowering>0. or town.field_guide.opened \
		or town.exploration.focus!="" or town.exploration.bridge.elapsed>=0. \
		or town.episodes.active_lot!=0 or town.dwellings.inside!=0 or town.echo_time>=0.

func advance(town,dt:float)->bool:
	hint=""
	if skills:skills.advance(town,dt)
	if not fires.enabled:return false
	appearance.advance(fires.count,dt)
	remaining=maxf(0.,remaining-dt)
	if room:room.update(town,dt)
	var night:bool=town.clock.is_night()
	var inside:bool=town.regions.inn.contains(town.player.global_position)
	var busy=blocked(town)
	var quiet=busy or town.discovery.line>0. or town.soundscape.prop.playing
	var down=Input.is_action_pressed("answer_echo")
	var key="Y" if town.using_gamepad else "F"
	var ward="十字键上" if town.using_gamepad else "G"
	if town.player.xr:
		key="左扳机"
		ward="左握"
	if town.exploration.rite.released() and not released:
		released=true
		fires.cleanse()
	if not fires.loans.is_empty() and Input.is_action_just_pressed("recall_fire"):
		fires.recall()
		tell("借火归身。旧事仍记在手记里。")
	if not busy and (fires.missing()>0 or not fires.charm):
		var near=inside and refuge.near(town)
		var result=refuge.recover(fires,inside,near and Input.is_action_just_pressed("answer_echo"),Input.is_action_just_pressed("burn_ward"),dt)
		if result!="":
			tell(result)
			if Input.is_action_just_pressed("burn_ward") and not fires.charm:town.score.cue("fire_charm")
		elif near:hint=key+" 上香 · 复火补符"
		elif inside and fires.missing()>0:hint="灯下歇息片刻可复火"
	else:refuge.rest=0.
	var active=night and not busy and not inside and not town.in_guest_room()
	var source=call_at(town) if active and not quiet and fires.count>0 else ""
	if room and active and not quiet and fires.count>0:source=room.source(town,source)
	var voice=room.inside and room.read_this_visit and room.stage(town)==Room.Memory.ACCOUNT
	if voice and night and not quiet and fires.count>0:source="promise"
	if source=="tree" and town.state.run.get("tree_reply",false):source=""
	if Room.NAMES.has(source) and remaining>0.:source=""
	room.offered=Room.NAMES.has(source)
	var lend=Room.NAMES.has(source)
	if fires.answer(source,down,dt,lend):
		fx.lost(fires.count,town.player.model.settings.camera_height)
		tell(["三火已灭，快走！","右肩也凉了。它跟上来了。","左肩一冷。回客栈能复火。"][fires.count])
		if lend:
			room.answered(town,source)
			if source not in ["keeper","promise"]:town.score.cue("fire_offer")
		elif source=="tree":
			town.state.run.tree_reply=true
			town.score.cue("fire_tree")
			tell("纸背透出两个字，沈照。和客栈账上的笔迹一样。")
	var touching=false
	var invited=skills and skills.follows>0. and not town.player.vessel
	if active and (fires.count<=1 or invited) and not (skills and skills.protects(town)):
		touching=shadow.advance(town,fires.count==0,dt)
	else:shadow.clear()
	fx.advance(dt,fires.count,quiet or inside or town.in_guest_room())
	if not busy:
		if remaining>0. and fires.held==0.:hint=message
		elif source!="":
			var cost="借出一盏，客栈不补" if lend else "会熄一盏阳火"
			if fires.count==1:cost=("借出" if lend else "将灭")+"最后一火，可能身亡"
			var who=Room.VOICE if voice else Room.NAMES.get(source,Calls.get(source,""))
			hint="按住 "+key+" 回应"+who+" · "+cost
			if fires.held>0.:hint+="  %.1f 秒  松开取消"%maxf(.1,Fires.HOLD-fires.held)
		if active and fires.count==0 and not (remaining>0. and fires.bond=="promise"):
			hint="阳火已尽 · "+("快跑，离它远些！" if touching else "甩开余影，奔向客栈")
		if active and fires.missing()>0 and fires.charm and fires.held==0.:hint+="  "+ward+" 用复火符自救"
	return fires.danger(active,touching,dt)

var ash:Node3D
static func valid(save)->bool:
	if save.run.has("wet_slip") and (save.run.wet_slip!=true or save.memory.has("passengers")):return false
	if save.memory.has("passengers") and save.memory.passengers!=true:return false
	if save.run.has("tree_reply") and save.run.tree_reply!=true:return false
	if save.run.has("survival"):
		var data=save.run.survival
		if not Fires.valid(data) or (data.bond!="" and data.bond!="sigil" and not Calls.has(data.bond) and not Room.NAMES.has(data.bond)):return false
		for id in data.get("loans",[]):
			if not Room.NAMES.has(id) or save.memory.get("fourth_room",0)<{"keeper":1,"pane":2,"promise":4}[id]:return false
	if save.memory.has("lost_at"):
		var point=save.memory.lost_at
		if not point is Vector3 or not point.is_finite() or point.length()>500.:return false
	return true

func restore(town):
	if skills:skills.clear()
	if room:room.reset()
	fires.restore(town.state.run.get("survival",Fires.new().snapshot()))
	town.state.run.erase("survival")
	released=town.exploration.rite.released()
	shadow.clear()
	refuge.rest=0.
	fx.clear()
	hint=""
	remaining=0.
	if ash:ash.hide()
	if town.state.memory.has("lost_at"):
		if not ash:
			ash=Node3D.new()
			ash.name="BurntPaper"
			town.add_child(ash)
			for i in 5:
				var scrap=MeshInstance3D.new()
				var paper=BoxMesh.new()
				paper.size=Vector3(.065,.006,.16)
				var mat=StandardMaterial3D.new()
				mat.albedo_color=Color("b58a4e") if i<2 else Color("322721")
				paper.material=mat
				scrap.mesh=paper
				ash.add_child(scrap)
				scrap.rotation.y=i*2.4
				scrap.position=Vector3(.04*i,.018,0).rotated(Vector3.UP,i*2.4)
		ash.global_position=town.state.memory.lost_at
		ash.show()

func perish(town):
	# Reuse the normal reset, never commit a cord choice or overwrite the last passage.
	town.state.memory.lost_at=town.player.global_position
	town.inner.imprint=town.inner.memory
	town.inner.return_to_gate(town)
	town.score.cue("fire_loss")
	tell("三火俱灭。再睁眼，又是山口。")
