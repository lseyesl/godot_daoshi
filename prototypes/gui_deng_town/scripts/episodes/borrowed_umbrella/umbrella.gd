extends RefCounted
## Only discoveries persist. No timer, moving sound or input buffer survives a load.
enum Beat { IDLE, FIRST, SECOND, LISTEN, ANSWER, RECORD, ECHO, RETRY }
const WET=preload("res://assets/foley/river-light.ogg")
const TAP=preload("res://assets/sfx/foley_tap.ogg")
const VOICE=preload("res://assets/foley/umbrella-farewell.ogg")
var town
var props
var sounds=[]
var speaker:=0
var beat:=Beat.IDLE
var timer:=0.
var taps:Array[float]=[]
var message:=0.
var moving:=false
var steps:=0
var delay:=0.
var behind:=Vector3.BACK
var shadow_time:=0.
var waiting:=false
var pause_left:=0.
var focus_time:=0.
var encounters:=0
var variation:=0
var travel:=0.
var rng:=RandomNumberGenerator.new()

func bind(host):
	town=host
	props=preload("res://scenes/episodes/borrowed_umbrella/props.tscn").instantiate()
	town.add_child(props)
	props.setup(town)
	for i in 4:
		sounds.append(town.AUDIO.emitter(props,"Reply%d"%i,Vector3.ZERO,10.,2.))
	reset()

func done()->bool:return town.state.memory.get("umbrella_sent",false)
func held()->bool:return town.state.run.get("umbrella",false)
func read_page()->bool:return town.state.memory.get("umbrella_paper",false)
func revealed()->bool:return town.state.run.get("umbrella_answer",false)
func tree_point()->Vector3:return town.walk.to_global(town.walk.TREE_BASE)

func busy()->bool:
	return town.encounter.active or town.pending_exchange or town.exchange.active or town.inner.age>=0. or town.exploration.rite.active() or town.exploration.active_ghost!=null or town.episodes.active_lot!=0 or town.echo_time>=0. or town.clock.cue_remaining>0.

func note()->String:
	if done():
		return "借伞 · 侧门多了一把刻在木头上的小伞。" if read_page() else "借伞 · 人已走了，纸铺侧门还夹着一张纸。"
	if revealed():
		if pause_left>0.:return "借伞 · 伞影移开了。"
		return "借伞 · 纸铺门上露出小字。把伞留在门边。"
	if not held():
		if read_page():return "借伞 · 纸上那把缺角的伞，像客栈檐下那把。"
		return "借伞 · 雨伞放回了客栈。" if town.state.run.get("umbrella_found",false) else ""
	if not town.clock.is_night():return "借伞 · 沿入镇街回老槐下，等暮鼓。"
	if busy():return "借伞 · 等铺里安静再来。"
	if read_page():return "借伞 · 婆婆敲两下，我回一下。"
	return "借伞 · 老槐旁的纸扎铺，侧门夹着一张纸。"

func focus()->String:
	if town.encounter.active or town.pending_exchange or town.exchange.active:return ""
	if town.target!="" and not town.target.begins_with("umbrella/"):return ""
	if town.target.begins_with("umbrella/") or beat!=Beat.IDLE or shadow_time>0. or focus_time>0.:
		if not held() and not done() and not read_page() and focus_time<=0.:return "借伞 · 檐下有水声" if town.target=="umbrella/take" else "借伞 · 门缝里的纸"
		if busy():
			if town.clock.cue_remaining>0. and held() and town.clock.is_night():return "借伞 · 暮鼓响了。"
			return ""
		return note()
	return ""

func say(line:String,duration:=4.):
	message=duration
	town.captions.show("umbrella",line,19)

func sound(stream,at:Vector3,pitch:=1.):
	var src=sounds[speaker]
	speaker=(speaker+1)%sounds.size()
	src.global_position=at
	src.stream=stream
	src.pitch_scale=pitch
	src.volume_db=-2.
	src.play()

func stop_beats():
	beat=Beat.IDLE
	taps.clear()
	timer=0.
	steps=0
	moving=false
	travel=0.
	shadow_time=0.
	props.shadow.hide()
	props.veil.hide()
	for ring in props.rings:ring.hide()
	props.tremor=0.
	for src in sounds:src.stop()

func reset():
	stop_beats()
	pause_left=0.
	focus_time=0.
	encounters=0
	travel=0.
	variation=0
	props.shadow.rotation.y=0.
	message=0.
	town.captions.clear("umbrella")
	props.animate(0.,held(),done(),revealed())

func near_door()->bool:
	return props.door.to_local(town.player.global_position).z>0. and town.visible_from_player(props.door.to_global(Vector3(0,1.,.1)))

func can_open_paper()->bool:
	return near_door() and not busy() and pause_left<=0. and beat not in [Beat.ANSWER,Beat.RECORD,Beat.ECHO,Beat.RETRY]

func open_paper():
	if not read_page():
		town.state.memory.umbrella_paper=true
		town.score.cue("rain_page")
		sound(town.AUDIO.LETTER,props.door.global_position+Vector3.UP)
	town.last_page="umbrella_paper"
	focus_time=6.

func offer(choice,button:String):
	if town.encounter.active or town.inner.age>=0.:return
	var at:Vector3=town.player.global_position
	if near_door():
		if busy():
			if choice.selected=="":choice.hint="等铺里安静再来"
			return
		if pause_left>0.:return
		if not held() or not town.clock.is_night():
			choice.offer("umbrella/paper",button+"翻看门缝里的练字纸",24)
		elif revealed():choice.offer("umbrella/leave",button+"斜放雨伞",24)
		elif beat in [Beat.ECHO,Beat.RETRY]:choice.hint="门里传来了回声……"
		else:
			var hint:=button+"用伞柄回应" if beat==Beat.LISTEN else "听门内动静……"
			if beat in [Beat.ANSWER,Beat.RECORD]:hint="……"
			if can_open_paper():hint+=("    "+town.book_button() if town.using_gamepad else "    J")+" 翻看练字纸"
			choice.offer("umbrella/tap",hint,24)
	elif done():return
	elif town.visible_from_player(props.rack.global_position+Vector3.UP*.87):
		choice.offer("umbrella/return" if held() else "umbrella/take",button+("放回缺角伞" if held() else "察看滴水的伞"),46 if at.distance_to(props.rack.global_position)<1.18 else 16)
	elif held() and not busy():
		if not town.clock.is_night() and at.distance_to(tree_point())<4.:
			choice.offer("umbrella/dusk",button+"在老槐下候暮",12)
		elif at.distance_to(props.rack.global_position)<4. and choice.selected=="":
			choice.offer("umbrella/try",button+"用伞柄试敲石面",2)

func use(id:String)->bool:
	match id:
		"umbrella/paper":
			open_paper()
			say("“婆婆敲两下，我回一下。”　纸背画了老槐和一把缺角伞。",6.)
		"umbrella/take":
			town.state.run.umbrella=true
			town.state.run.umbrella_found=true
			town.score.cue("rain_take")
			focus_time=7.
			say("伞柄刻着来路那棵老槐。树下刻了个“暮”字。"+("　Start 查手记" if town.using_gamepad else "　F1 查手记"),6.)
		"umbrella/return":
			var followed:bool=town.state.run.get("umbrella_follow",false) and town.clock.is_night()
			reset()
			town.state.run.erase("umbrella")
			town.state.run.erase("umbrella_answer")
			town.state.run.erase("umbrella_follow")
			say("伞一离手，身后的声音就停了。" if followed else "伞放回了檐下。水又滴了下来。")
		"umbrella/try":
			sound(TAP,town.player.global_position)
			say("石上两道浅窝，恰好容下伞柄。")
		"umbrella/dusk":
			waiting=true
			town.clock.hour=town.clock.DUSK-.001
			town.clock.advance(.002*town.clock.cycle_seconds/24.)
			waiting=false
			focus_time=10.
		"umbrella/tap":
			if beat in [Beat.ECHO,Beat.RETRY]:return false
			sound(TAP,props.door.global_position+Vector3.UP,1.22)
			props.tremor=.16
			if beat==Beat.LISTEN:
				beat=Beat.ANSWER
				taps=[.32]
				timer=.83
			else:
				if beat in [Beat.ANSWER,Beat.RECORD]:taps[-1]=clampf(.83-timer,.08,.83)
				taps.append(.32)
				beat=Beat.RECORD
				timer=.83
		"umbrella/leave":
			reset()
			town.state.memory.umbrella_sent=true
			town.score.cue("umbrella",14.)
			town.state.run.erase("umbrella")
			town.state.run.erase("umbrella_answer")
			sound(VOICE,props.door.global_position+Vector3.UP)
			say("门外的婆婆　“那便好。”",5.)
			pause_left=message
			focus_time=message
		_:return false
	props.animate(0.,held(),done(),revealed())
	return true

func knock(i:int):
	var point:Vector3=props.door.to_global(Vector3(.17 if i else -.17,0,.5))
	props.pulse(i,point)
	props.tremor=.24
	sound(TAP,point+Vector3.UP,.74)
	say("笃。" if i==0 else "笃。　笃。",3.)

func doorway(delta:float):
	town.exploration.cooldown=maxf(town.exploration.cooldown,.3)
	steps=0
	moving=false
	travel=0.
	props.shadow.rotation.y=0.
	props.shadow.show()
	props.shadow.global_position=props.floor_at(props.door.to_global(Vector3(0,0,1.35 if revealed() else .36)))
	if revealed():return
	timer-=delta
	if timer>0.:return
	match beat:
		Beat.IDLE,Beat.RETRY:
			beat=Beat.FIRST
			timer=.65
		Beat.FIRST:
			knock(0)
			beat=Beat.SECOND
			timer=.68
		Beat.SECOND:
			knock(1)
			town.state.run.umbrella_heard=true
			beat=Beat.LISTEN
		Beat.ANSWER:
			town.state.run.umbrella_answer=true
			town.score.cue("rain_reply",12.)
			pause_left=3.5
			say("伞影移开了。门上有一行小字……“我跟师姐上山了。”",7.)
		Beat.RECORD:
			beat=Beat.ECHO
			timer=.12
		Beat.ECHO:
			props.tremor=.18
			sound(TAP,props.door.to_global(Vector3(0,1.,-.5)),.92)
			timer=taps.pop_front()
			if taps.is_empty():
				say("门里学着我的敲法。再听一遍……")
				beat=Beat.RETRY
				timer=1.35

func follow(delta:float):
	var p:Vector3=town.player.global_position
	var velocity:Vector3=town.player.velocity
	velocity.y=0.
	if p.distance_to(tree_point())<4.:
		town.state.run.umbrella_follow=true
	if not town.state.run.get("umbrella_follow",false):return
	if town.dwellings.inside!=0 or town.regions.inn.contains(p) or town.regions.shop.contains(p):
		if moving or steps or shadow_time>0.:stop_beats()
		return
	if velocity.length()>.35:
		if not moving:travel=0.
		travel+=velocity.length()*delta
		behind=-velocity.normalized()
		moving=true
		steps=0
		shadow_time=0.
	elif moving:
		moving=false
		if travel<.6:return
		travel=0.
		variation=encounters if encounters<4 else rng.randi_range(1,5)
		if variation>=4:return
		steps=2
		delay=.22
	delay-=delta
	shadow_time-=delta
	props.shadow.visible=shadow_time>0.
	if delay>0. or (not moving and steps==0):return
	var direction:=behind
	var distance:=1.04 if steps==1 else 1.63
	if not moving:
		if variation==1:distance*=.48
		if variation==3:direction=-behind
	var point:=p+direction*distance+direction.cross(Vector3.UP)*(.16 if steps==1 else -.16)
	sound(WET,point,.85)
	delay=.57
	if not moving:
		props.pulse(2-steps,point)
		steps-=1
		if not steps:
			shadow_time=5.
			encounters+=1
			props.shadow.global_position=props.floor_at(p+direction*(.8 if variation==1 else 1.58))
			props.shadow.rotation.y=atan2(direction.x,direction.z)+(PI*.5 if variation==2 else 0.)
			if encounters==1:say("我停了。身后又走了两步。",2.4)

func advance(delta:float):
	pause_left=maxf(0.,pause_left-delta)
	focus_time=maxf(0.,focus_time-delta)
	props.animate(delta,held(),done(),revealed())
	if message>0.:
		message-=delta
		if message<=0.:town.captions.clear("umbrella")
	if not held():return
	# Reserve only the short stretch between the tree and the workshop.
	var at:Vector3=town.player.global_position
	if town.clock.is_night() and (at.distance_to(tree_point())<5. or at.distance_to(props.door.global_position)<4.):
		town.exploration.cooldown=maxf(town.exploration.cooldown,.35)
	if not town.clock.is_night() or busy():
		if beat!=Beat.IDLE or moving or steps or shadow_time>0.:stop_beats()
		return
	if near_door():
		if beat==Beat.IDLE and shadow_time>0. and message>0.:
			message=0.
			town.captions.clear("umbrella")
		doorway(delta)
	else:
		if beat!=Beat.IDLE:stop_beats()
		follow(delta)
