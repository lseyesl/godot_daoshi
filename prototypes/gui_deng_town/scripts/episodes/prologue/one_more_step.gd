extends "res://addons/horror_event_system/event.gd"
## Optional, local gate echo. The real keeper stays under the bridge ritual's control.
const Sight=preload("res://addons/horror_event_system/sight.gd")
const Foot=preload("res://assets/foley/stone-step-2.ogg")
const DAY="extra_step_day"
const NIGHT="extra_step_night"
const ZONE=AABB(Vector3(-.25,-.6,16.),Vector3(4.9,1.9,16.))
var town
var voice:AudioStreamPlayer3D
var echo
var pulse:=false
var forward:=Vector3.FORWARD
var rear:Vector3
var front:Vector3
var last_position:Vector3
var tail:=0.

func bind(host):
	town=host
	name="OneMoreStep"
	town.add_child(self)
	voice=town.AUDIO.emitter(town.soundscape,"UnpairedFoot",Vector3.ZERO,14.,4.)
	voice.stream=Foot
	last_position=town.player.global_position
	town.player.foot_contact.connect(_contact)
	cue.connect(_cue)
	cancelled.connect(clear_effects)
	finished.connect(_finish)

func _contact(_side):
	pulse=true

func clear_effects():
	if echo:echo.hide()
	voice.stop()
	tail=0.
	pulse=false

func restart():
	reset()
	clear_effects()
	last_position=town.player.global_position

func _finish(visual):
	town.state.run[NIGHT if visual else DAY]=true
	if echo:echo.hide()

func _step(at:Vector3,pitch:float):
	voice.global_position=at+Vector3.UP*.13
	voice.volume_db=-3.+2.*town.sky.effective_rain
	voice.pitch_scale=pitch
	voice.play(.103)
	tail=.42

func _show_at(point:Vector3):
	if not echo:
		echo=preload("res://scripts/apparition.gd").new()
		echo.name="GateReflection"
		echo.set_meta("story_dynamic",true)
		echo.position=town.to_local(point)
		echo.hem_erosion=.35
		echo.glow=1.35
		echo.tint=Color("9ac1ce")
		var figure=Node3D.new()
		figure.name="Figure"
		echo.add_child(figure)
		var visual=preload("res://addons/character_system/visual.gd").new()
		visual.name="Model"
		visual.profile=town.innkeeper.visual.profile
		figure.add_child(visual)
		town.add_child(echo)
		echo.apply_visibility(true)
	echo.global_position=point
	var facing=town.player.global_position-point
	echo.rotation.y=atan2(facing.x,facing.z)
	for pigment in echo.pigments:pigment.set_shader_parameter("stage_floor",point.y)
	echo.show()

func _cue(beat):
	var p=town.player.global_position
	match beat:
		&"extra":_step(p-forward*2.8+Vector3.LEFT*.64,.86)
		&"near":
			var outer=town.walk.to_global(Vector3(1.18,.05,30.85))
			var inner=town.walk.to_global(Vector3(3.15,.03,16.95))
			rear=outer if forward.z<0 else inner
			front=inner if forward.z<0 else outer
			_step(p-forward*1.5+Vector3.RIGHT*.38,.78)
		&"rear":_show_at(rear)
		&"vanish":
			echo.hide()
			_step(front,.81)
		&"front":_show_at(front)

func update(dt:float,free:bool)->bool:
	var p=town.player
	var pos:Vector3=p.global_position
	var moved=pos-last_position
	last_position=pos
	var step=pulse
	pulse=false
	tail=maxf(0.,tail-dt)
	var night:bool=town.clock.is_night()
	var local=town.walk.to_local(pos)
	var allowed:bool=free and ZONE.has_point(local) and moved.length()<1.5 \
		and not town.state.run.get(NIGHT if night else DAY,false) \
		and not (night and town.exploration.rite.released())
	if not allowed:
		interrupt()
		cooldown=maxf(0.,cooldown-dt)
		if not free or not ZONE.has_point(local):clear_effects()
		return tail>0.
	var speed=Vector2(moved.x,moved.z).length()/maxf(dt,.0001)
	if absf(moved.z)>.001 and phase in [Phase.APPROACH,Phase.FOLLOW]:
		forward=Vector3.FORWARD if moved.z<0 else Vector3.BACK
	var rear_visible=false
	var front_visible=false
	if phase in [Phase.WAIT_REAR,Phase.REAR,Phase.WAIT_FRONT,Phase.FRONT]:
		var at_rear=phase in [Phase.WAIT_REAR,Phase.REAR]
		var point=rear if at_rear else front
		if pos.distance_to(point)<1.55:
			interrupt()
			return false
		var observed=Sight.visible(p.camera,point,1,[p.get_rid()])
		rear_visible=at_rear and observed
		front_visible=not at_rear and observed
	advance(dt,true,night,speed,p.is_on_floor(),step,rear_visible,front_visible)
	return active() or tail>0.
