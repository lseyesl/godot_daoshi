extends RefCounted
## Free exploration only. All positions are evaluated in the streamed room.
const TRACKS=preload("house_tracks.gd").TRACKS
const Anomalies=preload("house_anomalies.gd")
var director=preload("res://addons/horror_event_system/director.gd").new()
var town
var sound
var home
var previous:=0
var approach:=0
var night:=false
var steps
var pulse:=false
var stopped:=false
var stride:=0.
var bed:=Vector3.ZERO
var dark:=false
var shadow
var setting
var shake:Tween
var entered:=false
var closed:=false
var enabled:=true

func bind(host,voice):
	town=host
	sound=voice
	enabled=ProjectSettings.get_setting("guideng/horror_events/enabled",true)
	steps=preload("res://addons/horror_event_system/event.gd").new()
	steps.name="RoomFootsteps"
	steps.first_steps=1
	steps.delay=.28
	town.add_child(steps)
	town.player.foot_contact.connect(contact)
	steps.cue.connect(after_stop)
	director.cue.connect(play)
	director.ended.connect(cleanup)

func contact(_side):
	if director.active=="echo":pulse=true

func after_stop(_beat):
	stopped=true

func reset():
	director.reset(town.state.run.get("house_events",{}))
	previous=town.dwellings.inside
	approach=0

func interact(h,action):
	if home!=h:return
	if director.active=="feast" and action=="door" and not h.opened:return
	if action=="door":closed=false
	if action=="lamp":dark=false
	director.stop()

func guarded(h)->bool:
	if h.lot in [3,9,10,12,22] or not h.content:return true
	if town.residents and town.residents.door_busy(h.lot):return true
	for route in town.episodes.routes.values():
		for step in route.steps:
			if step.lot==h.lot:return true
	return false

func choices(h,at_door:bool)->Dictionary:
	var list={}
	if guarded(h):return list
	if at_door:
		if night and h.lot in Anomalies.MEALS:list.feast=TRACKS.feast
		return list
	list.echo=TRACKS.echo
	if not night:return list
	if h.opened:list.intruder=TRACKS.intruder
	if h.content.flame.visible:list.lodging=TRACKS.lodging
	if h.sash and not h.vented:list.window=TRACKS.window
	for item in h.content.layout_items:
		if item.type=="bed":
			var c=item.rect.get_center()
			bed=h.to_global(Vector3(c.x,.32,c.y))
			list.bed=TRACKS.bed
			break
	return list

func attempt(h,at_door,fires):
	night=town.clock.is_night()
	if not director.offer(h.lot,night,fires<=1,choices(h,at_door)):return
	if town.discovery.last=="shutter" and town.discovery.voice.playing:town.discovery.silence(town)
	home=h
	town.state.run.house_events=director.visited.duplicate()
	entered=not at_door
	steps.reset()
	pulse=false
	stopped=false
	stride=0.
	if sound.active!="":sound.finish()

func advance(dt:float,busy:bool,step:float,fires:int)->bool:
	if not enabled:return false
	var homes=town.dwellings
	var id:int=homes.inside
	var start=id!=0 and previous==0
	previous=id
	var pos:Vector3=town.player.global_position
	if approach and homes.homes[approach].global_position.distance_squared_to(pos)>49.:approach=0
	if not home:
		director.advance(dt,false)
		if busy or director.cooldown>0. or (id!=0 and not start):return false
		if not id and (not town.clock.is_night() or homes.near_homes.is_empty()):return false
	var skills=town.survival.skills
	if skills and (skills.bell_time>0. or skills.bell.playing or skills.echo.playing):busy=true
	if town.has_meta("campaign") and (town.witnesses.walking or town.thread.beat>0. or town.thread.reveal_delay>0.):busy=true
	busy=busy or not town.allow_anomalies() or town.exploration.rite.active() or town.court_echo.elapsed>=0. or town.exploration.cooldown>0.
	if not home:
		if busy:return false
		if start and id!=approach:
			var h=homes.homes[id]
			var p=h.to_local(pos)
			if h.opened and h.at_door(p):attempt(h,false,fires)
		elif id==0:
			if not approach:
				for h in homes.near_homes:
					if h.lot not in Anomalies.MEALS or h.opened:continue
					var p=h.to_local(pos)
					if p.z<0. and h.at_door(p):
						approach=h.lot
						attempt(h,true,fires)
						break
		return home!=null
	var p:Vector3=home.to_local(pos)
	if id==home.lot:entered=true
	if busy or night!=town.clock.is_night() or guarded(home) or (entered and id!=home.lot) or (not entered and (id or p.z< -3. or absf(p.x-home.entry)>3.)):
		director.stop()
		return false
	if director.active=="echo" and not stopped:
		# VR may suppress the body animation. Use travelled distance only in this case.
		if town.player.xr and not town.player.model.is_physics_processing():
			stride+=step
			if stride>=.54:
				pulse=true
				stride=0.
		steps.advance(dt,true,false,step/maxf(.001,dt),town.player.is_on_floor(),pulse)
		pulse=false
	var clear=home.opened and home.fraction==1. and p.z>1.35 and not home.obstructed(p,town.player.capsule.radius)
	if clear and town.player.xr:
		var head=home.to_local(town.player.camera.global_position)
		clear=head.z>home.half_clearance+.45 and not home.obstructed(head,.35)
		for hand in town.player.xr.hands:
			if town.player.xr.tracked(hand) and home.obstructed(home.to_local(hand.global_position),.16):
				clear=false
	director.advance(dt,false,{"clear":clear,"walking":steps.contacts>0,"stopped":stopped,
		"near_bed":pos.distance_to(bed)<1.8,"opened":home.opened,"inside":entered})
	return true

func emit(key,at,db,to=null,rate=1.):
	sound.perform(key,at,at if to==null else to,db-(3. if town.player.xr else 0.),rate)

func play(action):
	var h=home
	var door=h.to_global(Vector3(h.entry,1.32,.07))
	var cam=town.player.camera
	var rear:Vector3=cam.global_basis.z.slide(Vector3.UP).normalized()
	var feet:Vector3=town.player.global_position+Vector3.UP*.14
	var back=feet+rear*1.65
	var desk=h.to_global(h.content.desk)
	match action:
		"close":
			h.set_open(false)
			closed=true
			emit("slam",door,-10.)
		"above":emit("above",door+Vector3.UP*1.5, -8.,feet+Vector3.UP*2.5)
		"approach":emit("bare",door-Vector3.UP*.92,-11.,back)
		"near","extra":emit("bare",back,-12.,back-rear*.42,.92 if director.index%2 else 1.1)
		"follow":emit("above",back,-12.,back+rear*.7)
		"under":emit("under",bed,-10.)
		"bed_laugh":emit("giggle",bed,-12.)
		"quiet":sound.finish()
		"giggle":emit("giggle",back+Vector3.UP*1.1,-15.,null,.82)
		"cry":emit("shriek",desk,-17.,null,.91)
		"shadow":
			emit("scratch",h.sash.global_position,-11.)
			var at=h.sash.position
			at.y=.18
			shadow=Anomalies.make_shadow(town,h,at-h.sash.basis.z*.65)
			shadow.rotation.y=PI*.5
			var model=shadow.get_node("Figure/Model")
			if model.play_action("walk",0.,1.,true):
				model.animation.seek(.23,true)
				model.animation.pause()
			shake=h.create_tween()
			shake.tween_property(h.sash,"rotation:x",1.08,.56)
		"shriek":emit("shriek",h.sash.global_position,-16.)
		"rattle":
			shake=h.create_tween()
			for angle in [0.,.28,0.,.16,0.]:shake.tween_property(h.sash,"rotation:x",angle,.085)
		"vanish":remove_shadow()
		"dark":
			dark=true
			h.content.illuminate(false)
			emit("wick",desk,-12.)
		"knock":emit("latch",door,-9.)
		"answer":emit("wall",desk,-10.)
		"feast":emit("feast",desk,-8.)
		"setting":
			sound.finish()
			place_bowl(h)

func place_bowl(h):
	var m=preload("res://scenes/parts/joinery/timber.gd").new()
	var kit=preload("res://scenes/interiors/keepsakes.gd").new()
	kit.m=m
	kit.bowl(Vector3.ZERO)
	for x in [-.012,.012]:m.box(Vector3(.16+x,.006,0),Vector3(.009,.01,.25),"643823")
	setting=MeshInstance3D.new()
	setting.mesh=m.finish()
	setting.position=h.content.desk+Vector3(-.17,.05,-.23)
	h.content.add_child(setting)

func remove_shadow():
	if is_instance_valid(shadow):shadow.queue_free()
	shadow=null

func cleanup(_id,completed):
	if sound.active!="":sound.finish()
	remove_shadow()
	if is_instance_valid(setting):setting.queue_free()
	setting=null
	if is_instance_valid(home):
		if dark and home.content:home.content.illuminate(true)
		if shake and home.sash:
			shake.kill()
			home.set_window(home.vented,true)
		if closed and not home.opened:
			if not completed:home.set_open(true)
			elif town.state.run.get("houses",{}).has(home.lot):town.state.run.houses[home.lot].opened=false
	shake=null
	dark=false
	closed=false
	home=null
