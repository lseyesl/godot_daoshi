extends RefCounted
const Memory=preload("memory.gd")
const Batch=preload("res://scripts/world/landscape_builder.gd")
const FRAME=Vector3(-3.14,-.035,-2.69)
const PANE=Vector3(1.85,1.36,-3.)
const NAMES={"keeper":"掌柜「还住第四间？借火认个字。」","pane":"窗内第四声「借火照门。」","promise":"掌柜「真要听完？」"}
const VOICE="门外是我的声音「借个火吧。」"
var outside:AudioStreamPlayer3D
var warmth:=OmniLight3D.new()
var glint:=OmniLight3D.new()
var rhythm:=0.
var frame:Node3D
var seam:Node3D
var door:Node3D
var knock:AudioStreamPlayer3D
var reply_time:=0.
var offered:=false
var window:AudioStreamPlayer3D
var at_window:=false
var knocks:=0
var delay:=0.
var inside:=false
var read_this_visit:=false
const NOTES=[
	"桥头掌柜认得我。客栈临河窗外，有人敲门。",
	"沈照的名牌下，竟有第四间客房。",
	"房中旧账写着「勿应门」。是我的字。",
	"掌柜说，我曾嘱他，见到自己也别开门。"
]

var threshold=preload("threshold.gd").new()

func bind(town):
	threshold.bind(town)
	town.innkeeper.figure.add_child(warmth)
	warmth.position=Vector3(0,1.28,.43)
	warmth.light_color=Color("ffa858")
	warmth.omni_range=1.32
	warmth.hide()
	town.regions.inn.anchor.add_child(glint)
	glint.position=PANE+Vector3(.49,.1,0)
	glint.light_color=Color("65ddcc")
	glint.omni_range=2.45
	glint.hide()
	frame=Node3D.new()
	frame.name="FourthDoor"
	frame.set_meta("story_dynamic",true)
	town.regions.inn.anchor.add_child(frame)
	frame.position=FRAME
	knock=town.AUDIO.emitter(frame,"BehindRentSlips",Vector3.UP*1.5,8.,3.)
	knock.stream=preload("res://assets/sfx/foley_fourth.ogg")
	knock.volume_db=-6.
	window=town.AUDIO.emitter(town.regions.inn.anchor,"AnswerAtPane",PANE,6.,2.)
	window.stream=preload("res://assets/foley/town/shutter.wav")
	window.volume_db=-10.
	seam=Batch.new()
	frame.add_child(seam)
	for side in [-1.,1.]:
		seam.block(Vector3(side*.57,1.2,0),Vector3(.048,2.42,.07),"241918")
	seam.block(Vector3(0,2.42,0),Vector3(1.18,.045,.07),"211615")
	seam.block(Vector3(0,.035,0),Vector3(1.12,.06,.07),"edbe79")
	seam.finish()
	var spill=OmniLight3D.new()
	spill.position=Vector3(0,1.82,.65)
	spill.light_color=Color("ffb05d")
	spill.omni_range=1.7
	spill.light_energy=.55
	seam.add_child(spill)
	seam.hide()
	door=Batch.new()
	frame.add_child(door)
	for i in 8:
		door.block(Vector3((i-3.5)*.136,1.19,.07),Vector3(.132,2.38,.065),["342321","452520","502e23"][i%3])
	for y in [.22,1.03,2.22]:
		door.block(Vector3(0,y,.113),Vector3(1.08,.08,.06),"251916")
	door.block(Vector3(0,1.65,.13),Vector3(.38,.93,.06),"a6733c")
	door.block(Vector3(.37,1.15,.145),Vector3(.12,.16,.06),"c49751")
	door.finish()
	door.scale.x=.82
	seam.scale.x=.82
	var label=Label3D.new()
	label.text="肆\n號"
	label.modulate=Color("1d1109")
	label.pixel_size=.0035
	label.outline_size=0
	label.font_size=76
	label.position=Vector3(0,1.65,.17)
	door.add_child(label)
	door.hide()

func stage(town)->int:
	return Memory.stage(town.state.memory)

func source(town,fallback:String)->String:
	var known=stage(town)
	if fallback=="ghost" and town.innkeeper.night_active and town.innkeeper.figure.is_visible_in_tree() \
		and town.player.global_position.distance_to(town.innkeeper.global_position)<5.:
		# Leave room to recognise the silhouette before showing its invitation.
		if town.player.desktop_eye() and town.player.global_position.distance_to(town.innkeeper.global_position)>2.7:return ""
		if known==Memory.UNKNOWN:return "keeper"
		if known==Memory.ACCOUNT:return "promise"
		return ""
	if known==Memory.INVITED:
		var local=town.regions.inn.anchor.to_local(town.player.global_position)
		if local.x>1.9 and local.distance_to(PANE)<3.35 and absf(local.z-PANE.z)<1.6:return "pane"
	return fallback

func answered(town,id:String):
	if not Memory.learn(town.state.memory,id):return
	var line={"keeper":"掌柜　看清了，沈照。你那间，得从临河窗外应门。","pane":"窗里落下一道门闩。柜旁的沈照牌，换成了肆号。","promise":"掌柜　你说，若再见着自己，千万别给他开门。"}
	if inside and id=="promise":
		line[id]="门外的我　你嘱咐过掌柜，见到自己，千万别开门。"
	var pose := ""
	if id == "keeper":pose = "doubt"
	elif id == "promise" and not inside:pose = "grief"
	town.survival.tell(line[id], pose, 5.)
	reply_time=5.
	var origin:Vector3=town.player.global_position
	if town.player.desktop_eye():
		if id=="pane":
			town.soundscape.play_prop(window.global_position,town.AUDIO.CREAK,-10.)
			return
		origin=outside.global_position if inside else town.innkeeper.figure.global_position+Vector3.UP*1.18
	town.soundscape.play_prop(origin,town.AUDIO.LETTER,-8.)

var keeper_adjusted:=false
var keeper_turn:=0.

func dress_keeper(town,dt:float):
	var actor=town.innkeeper
	if town.player.desktop_eye() and actor.night_active and actor.figure.visible:
		keeper_adjusted=true
		var distance=town.player.global_position.distance_to(actor.global_position)
		# The actor stays on the authored bridge mark. Preserve the river gaze.
		var near=1.-smoothstep(1.45,3.6,distance)
		keeper_turn=move_toward(keeper_turn,.25*near,.34*dt)
		actor.figure.rotation.y=actor.initial_transform.basis.get_euler().y-keeper_turn
		actor.accent.light_energy=actor.accent_energy*lerpf(.52,.18,near)
		warmth.position=Vector3(.26,.88,.24)
		warmth.omni_range=.72
		warmth.light_energy=.62+.08*sin(rhythm*TAU/2.4)
	elif keeper_adjusted:
		keeper_adjusted=false
		keeper_turn=0.
		actor.figure.transform=actor.initial_transform
		actor.accent.light_energy=actor.accent_energy*actor.manifestation
		warmth.position=Vector3(0,1.28,.43)
		warmth.omni_range=1.32

var knock_wait:=-1.
var vibration:=0.

func update_door(town,dt:float):
	var enabled:bool=inside and town.player.desktop_eye()
	if not enabled or not town.clock.is_night():
		knock_wait=-1.
		vibration=0.
	elif knock_wait>=0.:
		knock_wait-=dt
		if knock_wait<=0.:
			knock_wait=-1.
			outside.play()
			vibration=.48
	vibration=maxf(0.,vibration-dt)
	var shake=absf(sin(vibration*34.))*vibration/.48
	threshold.show_room(enabled,shake)

func update(town,dt:float):
	reply_time=maxf(0.,reply_time-dt)
	update_door(town,dt)
	var known=stage(town)
	var loans=town.survival.fires.loans
	rhythm=fmod(rhythm+dt,4.8)
	warmth.visible=town.clock.is_night() and loans.has("keeper")
	warmth.light_energy=1.42+.18*sin(rhythm*TAU/2.4)
	dress_keeper(town,dt)
	glint.visible=town.clock.is_night() and ((known==Memory.INVITED and warmth.visible) or loans.has("pane"))
	# Three short pulses, followed by a delayed fourth.
	var pulse=0.
	for beat in [.3,.74,1.18,2.53]:
		pulse=maxf(pulse,1.-absf(rhythm-beat)*5.)
	glint.light_energy=.92 if loans.has("pane") else .3+2.8*pulse
	seam.visible=town.clock.is_night() and known>=Memory.INVITED
	door.visible=seam.visible and known>=Memory.DOOR
	var quiet=town.survival.blocked(town) or town.discovery.line>0. or town.soundscape.prop.playing
	var by_pane=known==Memory.INVITED and seam.visible and not quiet and source(town,"")=="pane"
	threshold.paper.visible=town.player.desktop_eye() and glint.visible and known==Memory.INVITED and rhythm>=2.53 and rhythm<3.14
	if by_pane and not at_window:window.play()
	if not by_pane and window.playing:window.stop()
	at_window=by_pane
	if known!=Memory.UNKNOWN or not town.regions.inn.contains(town.player.global_position) or quiet:
		if knock.playing:knock.stop()
		return
	if knocks>=4:return
	delay-=dt
	if delay>0.:return
	knock.pitch_scale=.63 if knocks==3 else .87
	knock.play()
	knocks+=1
	delay=1.35 if knocks==3 else .44
	if knocks==4:town.survival.tell("墙后敲了四下。桥头掌柜知道墙后住着谁吗？")

func reset():
	knock_wait=-1.
	vibration=0.
	threshold.paper.hide()
	warmth.hide()
	glint.hide()
	rhythm=0.
	window.stop()
	at_window=false
	offered=false
	reply_time=0.
	if guest:
		outside.stop()
		guest.hide()
	inside=false
	knocks=0
	delay=0.
	knock.stop()
	seam.hide()
	door.hide()

var guest:Node3D
var back:Vector3
const GUEST=preload("res://scenes/episodes/fourth_room/guest.tscn")

func facing_exit(town)->bool:
	var p=town.player
	if not p.desktop_eye():return true
	var eye=guest.to_local(p.camera.global_position)
	if eye.distance_to(Vector3(0,1.4,3.75))>1.5:return false
	# At arm's length the latch falls below the viewport. Use the nearest
	# central panel at eye height, just in front of the back-wall collision.
	var panel=Vector3(clampf(eye.x,-.37,.37),clampf(eye.y,.85,1.85),3.99)
	return town.can_inspect("fourth/leave",guest.to_global(panel))

func offer(town,choice,button):
	if inside:
		if not read_this_visit and town.can_inspect("fourth/book",guest.to_global(guest.BOOK+Vector3.UP*.12)):
			choice.offer("fourth/book",button+"翻看床边旧账",60)
		if facing_exit(town):
			choice.offer("fourth/leave",button+"回到客栈",50)
		return
	if door.visible and town.clock.is_night() and not town.survival.blocked(town) \
		and town.regions.inn.contains(town.player.global_position) and town.can_inspect("fourth/enter",frame.to_global(Vector3(0,1.25,.25))):
		choice.offer("fourth/enter",button+"推开肆号房门",5)

func shift(town,pos:Vector3,yaw:float):
	var p=town.player
	p.reset_at(pos)
	p.orbit_yaw=yaw
	p.orbit_pitch=-.15
	p.model.rotation.y=yaw+PI
	p.in_dwelling=inside
	p.update_camera()
	town.soundscape.play_prop(pos,town.AUDIO.CREAK,-12.)

func use(town,id:String)->bool:
	if id=="fourth/book" and inside:
		read_this_visit=true
		Memory.learn(town.state.memory,"book")
		town.survival.tell("「若我回来，勿应门。」是我的字。")
		if stage(town)==Memory.ACCOUNT and town.clock.is_night():
			if town.player.desktop_eye():
				outside.position.z=4.24
				knock_wait=town.AUDIO.LEDGER.get_length()+.76
			else:
				outside.position.z=3.72
				outside.play()
		town.survival.remaining=6.
		town.soundscape.play_prop(guest.to_global(guest.BOOK),town.AUDIO.LEDGER,-9.)
		return true
	if id=="fourth/enter" and not inside:
		if not guest:
			guest=GUEST.instantiate()
			guest.position=Vector3(0,96.,0)
			town.regions.inn.anchor.add_child(guest)
			threshold.furnish(guest)
			outside=town.AUDIO.emitter(guest,"Outside",Vector3(0,1.4,3.72),12.,3.)
			outside.stream=knock.stream
			outside.pitch_scale=.65
		back=frame.to_local(town.player.global_position)
		read_this_visit=false
		inside=true
		guest.show()
		threshold.show_room(town.player.desktop_eye())
		shift(town,guest.to_global(Vector3(0,.06,2.52)),0.)
		return true
	if id=="fourth/leave" and inside:
		inside=false
		knock_wait=-1.
		vibration=0.
		outside.stop()
		guest.hide()
		shift(town,frame.to_global(back),PI)
		return true
	return false

func reserved(town)->bool:
	if inside or reply_time>0. or NAMES.has(town.survival.fires.pending):return true
	# Sightings are scheduled before the hold timer starts. Respect the visible
	# offer on this input frame too, including a second attempt after cancelling.
	return offered and (town.player.desktop_eye() or Input.is_action_pressed("answer_echo"))
