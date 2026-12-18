extends "res://addons/xr_system/rig.gd"
var town

func attach(host,simulation:bool):
	town=host
	var p=town.player
	name="PCVR"
	p.add_child(self)
	height=minf(p.capsule.height-.065,p.model.settings.camera_height+.08)
	if not start(simulation,ProjectSettings.get_setting("guideng/xr/render_scale",.9)):
		p.set_first_person(true)
		town.captions.show("xr","OpenXR 不可用，已进入桌面第一人称。",60)
		get_tree().create_timer(5.).timeout.connect(func():if is_instance_valid(host):host.captions.clear("xr"))
		queue_free()
		return
	setup_comfort()
	p.xr=self
	p.allow_views=false
	p.model.hide()
	p.camera=head
	var valley=town.get_node("Valley")
	if valley.terrain:valley.terrain.clipmap_target=head
	process_physics_priority=-40
	process_mode=Node.PROCESS_MODE_ALWAYS

func _physics_process(_dt):
	if not head:return
	if not refresh_focus() or get_tree().paused:
		axis=Vector2.ZERO
		comfort.aiming=false
		pad.hide()
		return
	if not simulated:locomotion(_dt)
	if simulated:
		head.rotation=Vector3(town.player.orbit_pitch,town.player.orbit_yaw,0.)
		for i in 2:
			hands[i].transform=head.transform*Transform3D(Basis.IDENTITY,Vector3((i*2-1)*.2,-.22,-.36))

var comfort=preload("res://addons/xr_system/comfort.gd").new()
var pad:=MeshInstance3D.new()
var dark:=MeshInstance3D.new()
var calibrating:=false
var blink:=0.

func setup_comfort():
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("8bdfc4")
	var ring=TorusMesh.new()
	ring.inner_radius=.19
	ring.outer_radius=.218
	ring.material=mat
	pad.mesh=ring
	add_child(pad)
	pad.hide()
	var screen=QuadMesh.new()
	screen.size=Vector2.ONE
	var black=mat.duplicate()
	black.albedo_color=Color.BLACK
	black.no_depth_test=true
	black.render_priority=127
	screen.material=black
	dark.mesh=screen
	head.add_child(dark)
	dark.position.z=-.08
	dark.hide()

func stick(hand)->Vector2:
	if not hand.get_is_active():return Vector2.ZERO
	var raw:Vector2=hand.get_vector2("primary")
	return raw.normalized()*clampf((raw.length()-.21)/.79,0.,1.)

func locomotion(dt:float):
	var p=town.player
	blink=maxf(0.,blink-dt)
	var left=stick(hands[0])
	var right=stick(hands[1])
	axis=Vector2(left.x,-left.y)
	var calibrate:bool=hands[1].is_button_pressed("primary_click")
	if calibrate and not calibrating:recenter()
	calibrating=calibrate
	# Move the capsule with physical steps. Never steer the tracked head.
	var displacement=head.global_position-p.global_position
	displacement.y=0.
	if displacement.length()>.015 and displacement.length()<1.:
		var was:Vector3=p.global_position
		p.move_and_collide(displacement)
		global_position-=p.global_position-was
	var gap=head.global_position-p.global_position
	dark.visible=blink>0. or Vector2(gap.x,gap.z).length()>.22
	if dark.visible:
		axis=Vector2.ZERO
		comfort.aiming=false
		pad.hide()
		return
	if right.y>.65 and absf(right.x)<.5 and p.is_on_floor():
		comfort.aiming=true
		axis=Vector2.ZERO
		comfort.landing=comfort.destination(p,p.body,hands[1].global_transform)
		pad.visible=comfort.landing.is_finite()
		if pad.visible:pad.global_position=comfort.landing
	elif comfort.aiming:
		if right.length()<.32 and hands[1].get_is_active() and pad.visible:
			var target=comfort.destination(p,p.body,hands[1].global_transform)
			if target.is_finite() and target.distance_to(comfort.landing)<.35:
				p.reset_at(target)
				blink=.12
				dark.show()
		comfort.aiming=false
		pad.hide()
	else:
		var angle=comfort.turn(right.x)
		if angle:snap(angle)
