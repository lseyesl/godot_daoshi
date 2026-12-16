extends RefCounted
## Only discoveries persist. No timer, moving sound or input buffer survives a load.
enum Beat { IDLE, FIRST, SECOND, LISTEN, ANSWER, RECORD, ECHO, RETRY }
const WET=preload("res://assets/foley/river-light.ogg")
const TAP=preload("res://assets/foley/wood-step-2.ogg")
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
	if done():return "借伞 · 侧门多了一把刻在木头上的小伞。"
	if revealed():return "借伞 · 纸铺门上露出小字。把伞留在门边。"
	if not held():
		if read_page():return "借伞 · 纸上那把缺角的伞，像客栈檐下那把。"
		return "借伞 · 雨伞放回了客栈。" if town.state.run.get("umbrella_found",false) else ""
	if not town.clock.is_night():return "借伞 · 沿入镇街回老槐下，等暮鼓。"
	if busy():return "借伞 · 等铺里安静再来。"
	if read_page():return "借伞 · 婆婆敲两下，我回一下。"
	return "借伞 · 老槐旁的纸扎铺，侧门夹着一张纸。"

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
	shadow_time=0.
	props.shadow.hide()
	props.veil.hide()
	for ring in props.rings:ring.hide()
	props.tremor=0.
	for src in sounds:src.stop()

func reset():
	stop_beats()
	message=0.
	town.captions.clear("umbrella")
	props.animate(0.,held(),done(),revealed())

func near_door()->bool:
	return props.door.to_local(town.player.global_position).z>0. and town.visible_from_player(props.door.to_global(Vector3(0,1.,.1)))

func offer(choice,button:String):
	if done() or town.encounter.active or town.inner.age>=0.:return
	var at:Vector3=town.player.global_position
	if near_door():
		if not held() or not town.clock.is_night():
			choice.offer("umbrella/paper",button+"翻看门缝里的练字纸",24)
		elif not busy():
			if revealed():choice.offer("umbrella/leave",button+"斜放雨伞",24)
			elif beat in [Beat.ECHO,Beat.RETRY]:choice.hint="门里传来了回声……"
			else:choice.offer("umbrella/tap",button+"用伞柄敲门",24)
		elif choice.selected=="":choice.hint="等铺里安静再来"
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
			town.state.memory.umbrella_paper=true
			town.last_page="umbrella_paper"
			sound(town.AUDIO.LETTER,props.door.global_position+Vector3.UP)
			say("“婆婆敲两下，我回一下。”　纸背画了老槐和一把缺角伞。",6.)
		"umbrella/take":
			town.state.run.umbrella=true
			town.state.run.umbrella_found=true
			say("檐下是干的。只有这把伞在滴水……伞柄磨平了，刻着一棵槐树。",6.)
		"umbrella/return":
			reset()
			town.state.run.erase("umbrella")
			town.state.run.erase("umbrella_answer")
			town.state.run.erase("umbrella_follow")
			say("伞一离手，身后的声音就停了。")
		"umbrella/try":
			sound(TAP,town.player.global_position)
			say("石上两道浅窝，恰好容下伞柄。")
		"umbrella/dusk":
			waiting=true
			town.clock.hour=town.clock.DUSK-.001
			town.clock.advance(.002*town.clock.cycle_seconds/24.)
			waiting=false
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
			town.state.run.erase("umbrella")
			town.state.run.erase("umbrella_answer")
			sound(VOICE,props.door.global_position+Vector3.UP)
			say("门外的婆婆　“那便好。”",5.)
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
		behind=-velocity.normalized()
		moving=true
		steps=0
		shadow_time=0.
	elif moving:
		moving=false
		steps=2
		delay=.22
	delay-=delta
	shadow_time-=delta
	props.shadow.visible=shadow_time>0.
	if delay>0. or (not moving and steps==0):return
	var point:=p+behind*(1.04 if steps==1 else 1.63)+behind.cross(Vector3.UP)*(.16 if steps==1 else -.16)
	sound(WET,point,.85)
	delay=.57
	if not moving:
		props.pulse(2-steps,point)
		steps-=1
		if not steps:
			shadow_time=5.
			props.shadow.global_position=props.floor_at(p+behind*1.58)
			say("我停了。身后又走了两步。",2.4)

func advance(delta:float):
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
		doorway(delta)
	else:
		if beat!=Beat.IDLE:stop_beats()
		follow(delta)
