extends RefCounted
## Town policy. Does not own interaction, quest progress, clock or player.
const Spatial=preload("res://addons/audio_horror/soundscape.gd")
const INDOOR=["above","scratch","latch","wall","slam","rat","wind","wick"]
const ALLEY=["dog","cat","cloth","tiles","slam","owl"]
const RIVER=["sob","drag","cloth","coin"]
const TEMPLE=["block","chant","gong","ash"]
const DISTANT=["reed","opera","rhyme","wedding"]
var events=preload("house_events.gd").new()
var sound:=Spatial.new()
var previous:Vector3
var walked:=0.
var stopped:=0.
var since:=0.
var cursor:={}
var pending_index:=-1
var well:Node3D
var place:=""
var strike:=-10.
var storm:=-1.
var day:=false
var last_fire:=3

func bind(town):
	events.bind(town,sound)
	sound.name="HorrorAudio"
	town.soundscape.add_child(sound)
	well=town.town.get_node_or_null("Props/well")
	sound.sounded.connect(_on_sound)
	reset(town)

func _on_sound(_id,_point):
	if pending_index>=0:cursor[place]=pending_index
	pending_index=-1

func reset(town):
	pending_index=-1
	events.reset()
	sound.reset()
	previous=town.player.global_position
	walked=0.
	stopped=0.
	since=0.
	cursor.clear()
	place=""
	strike=town.sky.last_strike
	storm=-1.
	day=not town.clock.is_night()
	last_fire=3

func location(town,p:Vector3)->String:
	if town.regions.hall.contains(p):return "hall"
	if town.regions.inn.contains(p) or town.regions.shop.contains(p) or town.dwellings.inside!=0:return "house"
	if p.y>13.:return "temple"
	if p.z< -19. and p.x> -5.:return "bank"
	return "street"

func reserved(town,allow_shutter:=false)->bool:
	var s=town.survival
	return town.in_guest_room() or town.field_guide.opened or town.inner.age>=0. or town.inner.lowering>0. \
		or town.exploration.focus!="" or town.exploration.bridge.elapsed>=0. or town.episodes.active_lot!=0 \
		or (town.discovery.voice.playing and not (allow_shutter and town.discovery.last=="shutter")) or town.discovery.line>0. or town.discovery.anomalies.active!="" \
		or town.soundscape.prop.playing or town.captions.entries.size()>0 or town.echo_time>=0. \
		or town.clock.cue_remaining>0. or town.wildlife.events.active not in ["","silence"] \
		or s.fires.held>0. or s.remaining>0. or town.discovery_reserved() \
		or (s.room and (s.room.knock.playing or s.room.at_window or s.room.offered))

func choose(town,ear:Vector3,f:Vector3,side:Vector3,fires:int):
	pending_index=-1
	var night=not day
	var indoor=place=="house" or place=="hall"
	var rain:float=town.sky.effective_rain
	var rear=ear-f*3.+side*1.35
	var rate=1. if town.cycle%2==0 else .84
	if storm>=0. and storm<.5 and sound.available("thunder"):
		sound.offer("thunder",ear+side*9.+Vector3.UP*5.,ear+side*12.,f,-5.,.16,false)
		storm=-1.
		return
	if since<3.:return
	if night and fires<=1 and not indoor:
		var near=ear-f*.85-side*.63
		for id in ["breath","whisper","drone"]:
			if sound.offer(id,near,near+side*.36,f,-20.,1.15,true,rate):return
	if night and place=="street" and walked>=3. and stopped>.28 and stopped<4. and sound.available("bare"):
		rear.y=town.player.global_position.y+.16
		if sound.offer("snap",rear-side*2.,rear,f,-7.,1.45,true,rate,"bare"):
			walked=0.
			return
	if since<6. or (place=="street" and since<12.):return
	if night and not indoor and well and well.global_position.distance_to(ear)<5.:
		var mouth=well.global_position+Vector3.UP*.72
		if sound.offer("well",mouth,mouth-Vector3.UP*.62,f,-9.,1.1,false):return
	var list:Array=ALLEY
	if day:list=["wick","cloth","wind"] if indoor else ["cloth","dog","tiles"]
	elif place in ["hall","temple"]:list=TEMPLE
	elif indoor:list=INDOOR
	elif place=="bank":list=RIVER
	elif town.cycle>0 and town.clock.hour<4.:list=DISTANT
	if rain>.63:list=["rain_tile","wind","tiles"] if indoor else ["wind","cloth"]
	var i:int=cursor.get(place,0)
	for offset in list.size():
		var id:String=list[(i+offset)%list.size()]
		if not sound.available(id):continue
		var start=rear
		var end=rear
		var db=-10.
		if id=="above":
			start=ear-side*2.3+Vector3.UP*2.15
			end=start+side*4.6
			db=-7.
		elif id in DISTANT or id in TEMPLE or id in ["dog","owl","sob"]:
			start=ear+side*7.-f*3.
			end=start+f*2.
			db=-11.
		elif indoor:
			start=ear+side*2.2
			end=start-f*1.35
		else:
			end=ear-side*2.4-f*2.
		if sound.offer(id,start,end,f,db,1.25 if night else .25,night and not indoor,rate):
			pending_index=i+offset+1
			return

func advance(town,dt:float):
	var p:Vector3=town.player.global_position
	var step=p.distance_to(previous)
	var next=location(town,p)
	var changed=place!=next or day==town.clock.is_night() or step>1.5
	day=not town.clock.is_night()
	place=next
	previous=p
	if changed:
		since=0.
		walked=0.
		stopped=0.
	since+=dt
	if step>.008 and step<1.5:
		walked+=step
		stopped=0.
	else:stopped+=dt
	if town.sky.last_strike!=strike:
		strike=town.sky.last_strike
		storm=1.65
	if storm>=0.:storm-=dt
	var cam=town.player.camera
	var f:Vector3=-cam.global_basis.z
	var side:Vector3=cam.global_basis.x*(1. if town.cycle%2==0 else -1.)
	var ear:Vector3=cam.global_position
	var fires:int=town.survival.fires.count if town.survival.fires.enabled else 3
	var priority=reserved(town,true) or not town.arrived or fires==0 or (last_fire<=1 and fires>1)
	var playing=events.advance(dt,priority or step>1.5,step,fires)
	var busy=priority or ((changed or town.discovery.voice.playing) and not playing)
	last_fire=fires
	if playing:pending_index=-1
	if not playing and not busy and sound.active=="" and sound.cooldown<=0.:
		choose(town,ear,f,side,fires)
	sound.advance(dt,ear,f,place,busy,[town.player.get_rid()])
	# Arrival refreshes these bases each tick. Apply only to natural beds.
	var mix=town.arrival_air
	if town.wildlife.events.active=="silence":mix.birds.night_db=-80.
	mix.birds.night_db=maxf(-80.,mix.birds.night_db-26.*sound.hush)
	mix.leaves.night_db-=8.*sound.hush
