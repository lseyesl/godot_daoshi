extends RefCounted
## Voluntary exploration skills. No access to quest progression or ritual inputs.
const Audio=preload("res://scripts/town_audio.gd")
var lake=preload("res://scripts/runtime/lake_echo.gd").new()
var gesture
var effects=preload("res://scripts/runtime/sigil_effects.gd").new()
var bell_time:=0.
var bell:AudioStreamPlayer3D
var echo:AudioStreamPlayer3D
var cooldown:=0.
var attention:=0.
var follows:=0.
var delay:=0.
var notice:=""
var notice_time:=0.
var pending:=""
var listening_at

func say(text:String):
	notice=text
	notice_time=2.4

func interrupt():
	lake.answering=false
	listening_at=null
	bell_time=0.
	delay=0.
	pending=""
	notice_time=0.
	bell.stop()
	echo.stop()


func bind(t):
	t.add_child(effects)
	lake.bind(t)
	t.Interaction.bind("listen_bell",KEY_B,JOY_BUTTON_B)
	t.Interaction.bind("draw_sigil",KEY_C,JOY_BUTTON_LEFT_STICK)
	page=Paper.new()
	t.field_guide.get_parent().add_child(page)
	page.setup(t)
	bell=Audio.emitter(t.player,"TravellersBell",Vector3(.3,1.,0),18.,6.)
	echo=Audio.emitter(t,"BellReply",Vector3.ZERO,30.,12.)
	bell.stream=t.exploration.rite.tones[1]
	bell.pitch_scale=1.23
	bell.volume_db=-9.
	echo.stream=bell.stream
	echo.pitch_scale=.66
	echo.volume_db=-7.
	if t.player.xr:
		gesture=preload("xr_ritual.gd").new()
		t.player.xr.ritual=gesture
		t.player.xr.add_child(gesture)
		gesture.setup(t.player.xr,page)
		bell.reparent(gesture.props.bell,false)
		bell.position=Vector3.ZERO
		return
	t.player.model.replaced.connect(equip.bind(t.player.model))
	equip(t.player.model)

func equip(model):
	gesture=preload("res://scripts/characters/ritual_gesture.gd").new()
	model.skeleton.add_child(gesture)
	gesture.setup(model,page)
	var drape=model.skeleton.get_node_or_null("ShenDrape")
	if drape:model.skeleton.move_child(drape,-1)
	if page.visible:gesture.begin("draw")

func clear():
	effects.reset()
	lake.reset()
	interrupt()
	timers.fill(0.)
	bell_time=0.
	page.close()
	gesture.stop()
	cooldown=0.
	attention=0.
	follows=0.
	delay=0.
	bell.stop()
	echo.stop()

func available(t)->bool:
	return t.survival.fires.enabled and t.player.playback_enabled and (not t.player.vessel or t.player.vessel==lake.boat) \
		and not t.survival.blocked(t) and not t.in_guest_room() and not t.exploration.rite.active() \
		and t.survival.room.reply_time<=0. and not Input.is_action_pressed("answer_echo") \
		and not t.regions.inn.contains(t.player.global_position) and t.court_echo.elapsed<0.

func open_paper(t,pad:=false):
	if available(t) and (absf(t.player.vessel.speed)<.45 if t.player.vessel else t.player.is_on_floor()):
		page.open(pad)
	else:
		say("松桨，等船停稳再画符" if t.player.vessel else "请在空闲时于街上站稳再画符")

func nearest(t,reach:float):
	if not t.clock.is_night() or timers[1]>0.:return null
	var closest=null
	var actors=t.apparitions.get_children()+[t.innkeeper]
	if t.survival.shadow.actor:actors.append(t.survival.shadow.actor)
	for ghost in actors:
		if (ghost!=t.survival.shadow.actor and not ghost.night_active) or not ghost.figure.is_visible_in_tree():continue
		var d=t.player.global_position.distance_to(ghost.figure.global_position)
		if d<=reach:
			closest=ghost.figure
			reach=d
	return closest

# Use the original anchors when the sighting itself is hidden. This never
# starts an apparition or changes its seen flag. Visible figures take priority
# only at equal range. Muting an echo does not change narrative audio.
const TRACES={
	"PaperArtisan":"剪刀轻响",
	"PaperEffigy":"纸衣擦地",
	"RiverLight":"水中灯响",
	"TempleKeeper":"殿前木鱼",
	"FerryWorker":"船桨叩岸"
}
func listen(t):
	var closest=nearest(t,22.)
	if not t.clock.is_night() or timers[1]>0.:return null
	var at=t.player.global_position
	var distance=at.distance_to(closest.global_position) if closest else 22.
	for ghost in t.apparitions.get_children():
		if not ghost.night_active or ghost.figure.is_visible_in_tree():continue
		if not TRACES.has(ghost.get_meta("actor_id","")):continue
		var d=at.distance_to(ghost.global_position)
		if d<distance:
			distance=d
			closest=ghost
	return closest

func ring(t)->bool:
	if not available(t):
		say("此刻不宜摇铃")
		return false
	if cooldown>0.:
		if delay<=0.:say("余音未散")
		return false
	cooldown=2.
	gesture.begin("bell")
	bell_time=.015 if t.player.xr else .34
	lake.answering=t.clock.is_night() and timers[1]<=0. and lake.listens(t)
	listening_at=null
	if t.has_method("listen_place") and t.clock.is_night() and timers[1]<=0. and not lake.answering:
		listening_at=t.listen_place()
	var answer=lake.tree if lake.answering else listening_at if listening_at else listen(t)
	var line="铃声散了，没有回应"
	if answer:
		var gap:Vector3=answer.global_position-t.player.global_position
		var local=gap.rotated(Vector3.UP,-(t.player.xr.heading() if t.player.xr else t.player.orbit_yaw))
		var side=["前","右前","右","右后","后","左后","左","左前"][posmod(roundi(atan2(local.x,-local.z)*4./PI),8)]
		line="回响在"+side+"方 · "+("近在身旁" if gap.length()<6. else "不远" if gap.length()<13. else "远处")
		var trace=TRACES.get(answer.get_meta("actor_id",""),"")
		echo.pitch_scale=.66 if trace=="" else .49
		if trace!="":line+=" · "+trace
		if listening_at:line="回响 · "+t.answer_place(listening_at)
		if lake.answering:line+=" · 孤树下有桨声"
		echo.global_position=answer.global_position+Vector3.UP
		delay=.76+gap.length()*.022
	if protects(t):line+="　符力尚在"
	elif t.clock.is_night():
		if attention>0.:
			follows=12.
			line+="　有影跟来了"
		else:line+="　再摇恐招来余影"
		attention=7.
	pending=line
	if delay<=0.:delay=.86
	say("静听铃音…")
	return true

func advance(t,dt:float):
	lake.advance(t,self,dt)
	notice_time=maxf(0.,notice_time-dt)
	if notice_time<=0.:notice=""
	for i in 3:timers[i]=maxf(0.,timers[i]-dt)
	effects.advance(t.player,timers[2],follows>0. or t.survival.fires.count<=1,dt)
	cooldown=maxf(0.,cooldown-dt)
	attention=maxf(0.,attention-dt)
	follows=maxf(0.,follows-dt)
	if bell_time>0.:
		bell_time-=dt
		if bell_time<=0.:
			bell.play()
			t.wildlife.hear_bell()
	if delay>0.:
		delay-=dt
		if delay<=0.:
			if available(t):
				if t.clock.is_night() and pending.begins_with("回响"):
					echo.play()
					if lake.answering and lake.listens(t):lake.heard=true
					if listening_at and listening_at==t.dwellings.homes.get(9):t.state.run.heard_drawer=true
				say(pending)
			pending=""

const Paper=preload("res://scripts/interaction/sigil.gd")
const DURATIONS=[24.,36.,90.]
var page
var timers:=[0.,0.,0.]
var threshold:=Vector3.ZERO

func door(t):
	for h in t.dwellings.near_homes:
		var p=h.to_local(t.player.global_position)
		if p.z<=0. and h.at_door(p) and h.lot!=t.dwellings.SHOP:return h
	return null

func protects(t)->bool:
	return timers[0]>0. or timers[1]>0. or (timers[2]>0. and threshold.distance_to(t.player.global_position)<5.)

func refusal(t,k:int)->String:
	if not available(t):return "此处不可施符"
	if not t.clock.is_night():return "白昼练笔，不耗阳火"
	if timers[k]>0.:return "此符仍有效"
	if t.survival.fires.count<=1:return "最后一火不可耗用"
	if t.player.vessel:
		if k!=1:return "船上仅可镇魂"
		return "" if lake.can_cast(t) else "先听铃，停在孤树旁"
	if k==1 and nearest(t,9.)==null:return "九米内没有应铃亡魂"
	if k==2 and not door(t):return "请站在住宅门外"
	return ""

func cast(t,k:int)->bool:
	if not page.visible or not page.complete or page.kind!=k or refusal(t,k)!="":return false
	var survival=t.survival
	if not survival.fires.spend_for_sigil():return false
	if k==2:
		var house=door(t)
		threshold=house.to_global(Vector3(house.entry,0.,0.))
		effects.post(house,Paper.GLYPHS[k])
		if t.has_method("ward_read"):t.ward_read(house)
	if k==1:
		attention=0.
		delay=0.
		echo.stop()
	var point=t.player.global_position+Vector3.UP*.12
	if k==1 and t.player.vessel:
		point=lake.boat.to_global(Vector3(0,.32,-1.))
		lake.reveal(t)
	elif k==1:point=nearest(t,9.).global_position+Vector3.UP*.3
	elif k==2:point=threshold+Vector3.UP*.35
	effects.burst(point,k==0)
	timers[k]=DURATIONS[k]
	survival.shadow.clear()
	survival.fx.lost(survival.fires.count,t.player.model.settings.camera_height)
	survival.tell(Paper.NAMES[k]+"已成 · 熄去一盏阳火")
	return true

func status(t)->String:
	var parts=[]
	var cue=lake.hint(t)
	if cue!="" and available(t):parts.append(cue)
	for i in 3:
		if timers[i]>0.:
			var name=["避影","镇魂","门前"][i]
			if i==2 and threshold.distance_to(t.player.global_position)>=5.:name="门外留符"
			parts.append(name+" %d秒"%ceili(timers[i]))
			if timers[i]<=5. and t.survival.fires.count==1:parts.append("回店避影")
	return "  ".join(parts)
