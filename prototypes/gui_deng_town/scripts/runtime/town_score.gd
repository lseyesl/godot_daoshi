extends AudioStreamPlayer
## One non-spatial score voice. Scene ownership also stops playback on reload.
const Catalog=preload("score_catalog.gd")
const NIGHT_TRACK := "night_ritual"
var current:=""
var pending:=""
var remaining:=0.
var origin:=Vector3.ZERO
var town
var danger:=""
var gain:=-17.
var phase:=false
var fires:=3
var room:=0
var room_inside:=false
var tea_seen:=false
var temple_seen:=false
var exchange_active:=false
var has_chapter:=false
var seen:={}
var last_cycle:=-1

func bind(host):
	town=host
	has_chapter="encounter" in town
	reset()

func reset():
	silence()
	if not town:return
	danger=""
	seen.clear()
	last_cycle=town.cycle
	tea_seen=false
	temple_seen=false
	exchange_active=false
	phase=town.clock.is_night()
	fires=town.survival.fires.count if town.survival else 3
	room=town.state.memory.get("fourth_room",0)
	room_inside=town.in_guest_room()

func silence():
	stop()
	current=""
	pending=""

func cue(id:String,window:=7.):
	if not town:return
	assert(Catalog.MUSIC.has(id),id)
	pending=id
	remaining=window
	origin=town.player.global_position

func once(id:String):
	if not seen.has(id):
		seen[id]=true
		cue(id,9.)

func start_track(id:String,db:float,repeat:=false):
	var path:String="res://assets/music/score_"+id+".ogg" if Catalog.MUSIC.has(id) else Catalog.SFX[id][1]
	var audio:AudioStream=load(path)
	if repeat:
		audio=audio.duplicate()
		audio.loop=true
	stream=audio
	current=id
	gain=db
	volume_db=db if not repeat else -45.
	play()

func blocked()->bool:
	var t=town
	if t.clock.cue_remaining>0. or t.inner.age>=0. or t.inner.bell.playing or t.court_echo.elapsed>=0.:return true
	if t.exploration.rite.active() or t.exploration.bridge.elapsed>=0. or t.exploration.active_ghost:return true
	if t.extra_step and t.extra_step.tail>0.:return true
	if t.survival:
		var skills=t.survival.skills
		if skills and (skills.bell_time>0. or skills.bell.playing or skills.echo.playing):return true
		if skills and skills.lake.knock and (skills.lake.knock.playing or skills.lake.repeat>0.):return true
		if t.survival.room and t.survival.room.knock.playing:return true
	if t.discovery.voice.playing or t.soundscape.prop.playing or t.echo_time>=0.:return true
	if t.horror_audio and t.horror_audio.sound.active!="":return true
	if t.has_meta("campaign") and (t.witnesses.walking or t.thread.beat>0. or t.thread.reveal_delay>0.):return true
	if has_chapter and (t.umbrella.beat!=t.umbrella.Beat.IDLE or t.exchange.active or t.yard.elapsed>=0.):return true
	return false

func observe():
	var t=town
	var threat=""
	if last_cycle!=t.cycle:
		seen.clear()
		last_cycle=t.cycle
		tea_seen=false
		temple_seen=false
	if t.target=="umbrella/dusk":once("rain_tree")
	if t.discovery.last=="letter_echo" and t.discovery.line<=0. and not t.arrived:once("gate_echo")
	if t.has_meta("campaign") and phase and not t.state.permanent.has("bow") and not t.inner.armed:
		var distance=t.player.global_position.distance_to(t.witnesses.COURT)
		if distance>4. and distance<9.:once("bow_yard")
		if distance<3. and (current=="bow_yard" or pending=="bow_yard"):silence()
	if t.survival:
		var count=t.survival.fires.count
		var ash=t.survival.ash
		if is_instance_valid(ash) and ash.visible and t.player.global_position.distance_to(ash.global_position)<2.:once("fire_ash")
		if t.survival.skills:
			var lake=t.survival.skills.lake
			if lake.heard and t.player.vessel and not lake.close(t):once("lake_tree")
			if lake.close(t) and (current=="lake_tree" or pending=="lake_tree"):silence()
		if count==0:threat="fire_zero"
		if fires!=count:
			if count==1 and fires>1 and pending=="":cue("fire_low")
			elif count==3 and fires<3 and pending=="":cue("fire_safe")
			fires=count
		var next=t.state.memory.get("fourth_room",0)
		if next!=room:
			room=next
			if room>0:cue(["","fourth_hint","fourth_door","fourth_book","fourth" if t.in_guest_room() else "fourth_out"][room])
		if t.in_guest_room()!=room_inside:
			room_inside=t.in_guest_room()
			if room_inside:cue("fourth_again" if room>=3 else "fourth_inside")
			else:silence()
	if has_chapter:
		if t.encounter.chasing:threat="pursuit"
		if exchange_active and not t.exchange.active and not t.encounter.chasing:
			cue(["inn","inn_return","inn_familiar"][mini(t.cycle,2)])
		exchange_active=t.exchange.active
		if not tea_seen and not t.soundscape.prop.playing and t.captions.entries.has("tea"):
			tea_seen=true
			t.soundscape.play_prop(t.tea.global_position,preload("res://assets/sfx/foley_tea.ogg"),-17.)
			cue("inn_tea")
	if phase and not temple_seen and t.regions.hall.contains(t.player.global_position):
		temple_seen=true
		cue("temple_again" if t.inner.memory!="" else "temple")
	if threat!=danger:
		stop()
		current=""
		danger=threat
		if danger!="":pending=""

func _notification(what):
	if what==NOTIFICATION_PAUSED and town:silence()

func _physics_process(delta):
	if not town:
		if playing:volume_db=move_toward(volume_db,gain,delta*60.)
		return
	if phase!=town.clock.is_night():
		phase=town.clock.is_night()
		if pending not in ["return","fire_loss","end_names","end_words","thread_loom"]:silence()
	observe()
	remaining-=delta
	if pending!="" and (remaining<=0. or origin.distance_to(town.player.global_position)>12.):pending=""
	if blocked():
		if playing:stop()
		current=""
		return
	var talking=not town.captions.entries.is_empty()
	if danger!="":
		if not playing and not talking:start_track(danger,-19.,true)
	elif pending!="" and (not talking or pending in ["end_names","end_words"]):
		start_track(pending,-17.)
		if talking:volume_db=gain-12.
		pending=""
	elif phase and not playing and not talking:
		start_track(NIGHT_TRACK,-17.,true)
	if playing:
		var target:=gain-(12. if talking else 0.)
		if current==NIGHT_TRACK:
			target-=14.*town.soundscape.mixer.shelter
		volume_db=move_toward(volume_db,target,delta*85.)
