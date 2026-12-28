extends RefCounted
## Gameplay state belongs to the active run. The clock's ordinary dawn never
## changes inventory or calls return_to_gate().
var WEST:Vector3
var EAST:Vector3
var bell_frame:Transform3D
const ACTIONS={"drum":"归还鼓槌","names":"拓下四人的姓名","words":"拓下那一夜的口供","rope":"牵动内绳"}
var cord:Node3D
var tags:Node3D
var mallet:Node3D
var lamp:OmniLight3D
var veil:ColorRect
var hit:AudioStreamPlayer3D
var armed:=false
var lowering:=0.
var imprint:=""
var memory:=""
var age:=-1.
var message_time:=0.
var hint:=""
var bell:AudioStreamPlayer

func piece(node,pos,size,tint,angle:=0.):
	var mesh=BoxMesh.new()
	mesh.size=size
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(tint)
	mesh.material=mat
	var shape=MeshInstance3D.new()
	shape.mesh=mesh
	node.add_child(shape)
	shape.position=pos
	shape.rotation.z=angle

func setup(town):
	WEST=town.anchors.point("temple.drum",Vector3(1.08,1.17,0)/.84)
	EAST=town.anchors.point("temple.bell",Vector3(-1.24,1.22,0)/.84)
	bell_frame=town.anchors.frame("temple.bell").orthonormalized()
	cord=Node3D.new()
	cord.name="InnerRope"
	town.add_child(cord)
	cord.global_position=EAST
	cord.global_basis=bell_frame.basis*Basis(Vector3.UP,PI/2.)
	cord.hide()
	piece(cord,Vector3(0,.71,0),Vector3(.054,1.83,.054),"9b442c")
	for k in 5:piece(cord,Vector3(0,-.12+k*.04,0),Vector3(.104,.034,.104),"c69852")
	piece(cord,Vector3(0,-.31,0),Vector3(.09,.29,.09),"782419")
	tags=Node3D.new()
	cord.add_child(tags)
	for side in [-1,1]:
		piece(tags,Vector3(side*.39,.45,0),Vector3(.84,.022,.022),"9b442c",side*.17)
		piece(tags,Vector3(side*.74,.25,0),Vector3(.23,.56,.04),"d4b477")
		var label=Label3D.new()
		label.text="姓\n名" if side<0 else "口\n供"
		label.font_size=76
		label.pixel_size=.0021
		label.shaded=true
		label.outline_size=0
		label.modulate=Color("422514")
		tags.add_child(label)
		label.position=Vector3(side*.74,.25,-.024)
		label.rotation.y=PI
	mallet=Node3D.new()
	town.add_child(mallet)
	mallet.position=WEST+Vector3(0,-.54,-.32)
	mallet.rotation=Vector3(-.34,0,1.24)
	mallet.hide()
	piece(mallet,Vector3.ZERO,Vector3(.92,.055,.055),"ac865a")
	piece(mallet,Vector3(.34,0,0),Vector3(.17,.22,.17),"902d23")
	hit=town.AUDIO.emitter(town,"ReturnedMallet",WEST,20.,4.)
	hit.stream=town.clock.evening_drum.stream
	lamp=town.point_light(EAST+Vector3(0,.15,-.42),Color("f9af67"),0.,3.6)
	bell=AudioStreamPlayer.new()
	bell.stream=town.clock.morning_bell.stream
	bell.volume_db=-8.
	town.add_child(bell)
	var layer=CanvasLayer.new()
	layer.layer=10
	town.add_child(layer)
	veil=ColorRect.new()
	veil.color=Color(.82,.83,.77,0.)
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.hide()

func target(town)->String:
	if age>=0. or not town.facts().token or not town.clock.is_night():return ""
	if town.clock.cue_remaining>0. or town.court_echo.elapsed>=0. or lowering>0.:return ""
	if not armed:return "drum" if town.quest.can_start("drum",town.facts()) and town.visible_from_player(WEST) else ""
	if not town.visible_from_player(EAST):return ""
	if not imprint.is_empty():return "rope" if town.quest.can_start("rope",town.facts()) else ""
	if not town.quest.can_start("rub",town.facts()):return ""
	return "names" if (town.player.global_position-EAST).dot(bell_frame.basis.z)>0. else "words"

func say(town,text):
	hint=text
	town.captions.show("inner",text,50)
	message_time=3.2

func interact(town,key):
	if key.is_empty() or key!=target(town):return
	match key:
		"drum":
			armed=true
			mallet.show()
			hit.play()
			town.score.cue("temple_rope")
			cord.show()
			lowering=1.25
			advance(town,0.)
			say(town,town.cues.line("drum"))
		"names","words":
			imprint=key
			tags.hide()
			town.soundscape.play_prop(EAST,preload("res://assets/sfx/foley_rub.ogg"),-8.)
			town.score.cue("temple_"+key)
			say(town,town.cues.line("rub",key))
		"rope":
			age=0.
			veil.show()
			town.soundscape.play_prop(EAST,preload("res://assets/sfx/foley_rope.ogg"),-12.)
			bell.play()
			town.court_echo.clear()
	town.refresh_journal()

func advance(town,dt:float):
	if lowering>0.:
		lowering=maxf(0.,lowering-dt)
		var raised=smoothstep(0.,1.25,lowering)
		cord.scale.y=1.-raised*.98
		cord.position.y=EAST.y+1.56*raised
	if message_time>0.:
		message_time-=dt
		if message_time<=0.:town.captions.clear("inner")
	lamp.light_energy=1.85 if armed and town.clock.is_night() else 0.
	if age<0.:return
	age+=dt
	veil.color.a=smoothstep(.08,1.15,age)*(1.-smoothstep(1.48,2.62,age))
	if armed:
		cord.position.y=EAST.y-.28*smoothstep(0.,.48,age)
		if age>=1.22:
			# Loading a save also uses return_to_gate. Only the cord commits a passage.
			town.passage.record(town)
			return_to_gate(town)
			if town.has_meta("campaign"):town.ending.finish(memory)
			if not town.has_meta("campaign") or town.ending.age<0.:town.score.cue("return",13.)
	if age>=2.65:
		age=-1.
		veil.hide()

func return_to_gate(town,from_save:=false):
	town.score.silence()
	hit.stop()
	memory=imprint
	imprint=""
	armed=false
	cord.hide()
	tags.show()
	mallet.hide()
	town.state.memory.imprint=memory
	town.state.reset_cycle()
	town.dwellings.restore(town)
	town.exploration.reset(town)
	town.arrived=false
	town.ritual_done=false
	town.found.clear()
	for item in town.item_nodes.values():item.show()
	if is_instance_valid(town.hanging_lantern):town.hanging_lantern.queue_free()
	if is_instance_valid(town.hook_light):town.hook_light.queue_free()
	town.hanging_lantern=null
	town.hook_light=null
	town.echo_time=-1.
	town.echoes=0
	town.captions.reset()
	message_time=0.
	town.clock.cue_remaining=0.
	town.desk_light.light_energy=1.1
	town.player.unease=false
	town.tension=0.
	town.clock.hour=fposmod(town.clock.starting_hour,24.)
	town.clock.evening_drum.stop()
	town.clock.morning_bell.stop()
	town.phase_notice=0.
	town.set_apparitions_night(false)
	town.set_apparitions_night(town.clock.is_night())
	town.court_echo.clear()
	town.court_echo.spent=false
	var p=town.player
	p.reset_at(p.spawn)
	if town.arrival_air:p.begin_return(not from_save)
	var valley=town.get_node("Valley")
	valley.last_safe=p.spawn
	valley.phase="approach"
	valley.checkpoints.history.clear()
	valley.checkpoints.remember(p.spawn,valley.phase)
	p.orbit_yaw=0.
	p.orbit_pitch=-.14
	p.model.rotation.y=PI
	p.update_camera()
	if town.survival:town.survival.restore(town)
	town.refresh_journal()
