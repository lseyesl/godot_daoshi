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
	left_hand=preload("res://addons/xr_system/hand.gd").new()
	right_hand=preload("res://addons/xr_system/hand.gd").new()
	setup_comfort()
	p.xr=self
	p.allow_views=false
	p.model.hide()
	p.camera=head
	hands[0].add_child(left_hand)
	hands[1].add_child(right_hand)
	left_hand.build(false)
	right_hand.build(true)
	setup_display()
	var valley=town.get_node("Valley")
	if valley.terrain:valley.terrain.clipmap_target=head
	process_physics_priority=-40
	process_mode=Node.PROCESS_MODE_ALWAYS

func _input(event):
	# A SubViewport without a container does not receive desktop events.
	if simulated and head and event.is_action_pressed("field_guide"):
		town.field_guide.toggle_book()
		get_viewport().set_input_as_handled()

func _physics_process(_dt):
	if not head:return
	if not refresh_focus():
		release_actions()
		ready_hands.fill(false)
		blocked=true
		axis=Vector2.ZERO
		comfort.aiming=false
		pad.hide()
		return
	if not simulated:
		var buttons=read_buttons()
		if blocked:
			previous=buttons.duplicate()
			blocked=false
		update_hands()
		apply_buttons(buttons)
	if get_tree().paused:
		axis=Vector2.ZERO
		comfort.aiming=false
		pad.hide()
		return
	if not simulated:locomotion(_dt)
	if simulated:
		head.rotation=Vector3(town.player.orbit_pitch,town.player.orbit_yaw,0.)
		for i in 2:
			hands[i].transform=head.transform*Transform3D(Basis.IDENTITY,Vector3((i*2-1)*.2,-.22,-.36))

		update_hands()

func setup_display():
	var display=SubViewport.new()
	display.size=Vector2i(1280,800)
	display.transparent_bg=true
	display.disable_3d=true
	display.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(display)
	var hud:CanvasLayer=town.field_guide.get_parent()
	hud.reparent(display,false)
	var plane=Sprite3D.new()
	plane.texture=display.get_texture()
	plane.pixel_size=.00155
	plane.no_depth_test=true
	plane.render_priority=110
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.add_child(plane)
	plane.position.z=-1.65

var comfort=preload("res://addons/xr_system/comfort.gd").new()
var pad:MeshInstance3D
var dark:MeshInstance3D
var calibrating:=false
var blink:=0.

func setup_comfort():
	pad=MeshInstance3D.new()
	dark=MeshInstance3D.new()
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
	if not tracked(hand) or not ready_hands[hands.find(hand)]:return Vector2.ZERO
	var raw:Vector2=hand.get_vector2("primary")
	return raw.normalized()*clampf((raw.length()-.21)/.79,0.,1.)

func locomotion(dt:float):
	var p=town.player
	blink=maxf(0.,blink-dt)
	var left=stick(hands[0])
	var right=stick(hands[1])
	axis=Vector2(left.x,-left.y)
	var calibrate:bool=ready_hands[1] and hands[1].is_button_pressed("primary_click")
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
		if right.length()<.32 and tracked(hands[1]) and pad.visible:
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

var left_hand
var right_hand
var previous:Dictionary={}
var injected:Dictionary={}
var pointed:=""
var blocked:=true
var ready_hands:=[false,false]

func tracked(hand)->bool:
	return simulated or (hand.get_is_active() and hand.get_has_tracking_data())

func read_buttons()->Dictionary:
	var state={}
	for i in 2:
		var h=hands[i]
		if not tracked(h):
			ready_hands[i]=false
			continue
		# Reconnect only at neutral to avoid involuntary movement or borrowing.
		if not ready_hands[i]:
			if h.get_vector2("primary").length()>.21 or h.is_button_pressed("primary_click"):continue
			if h.get_float("trigger")>.2 or h.get_float("grip")>.2:continue
			if h.is_button_pressed("ax_button") or h.is_button_pressed("by_button"):continue
			if h.is_button_pressed("trigger_click") or h.is_button_pressed("grip_click"):continue
			ready_hands[i]=true
		var names=["answer_echo","burn_ward","recall_fire","guide"] if i==0 else ["use","grab","hill","bridge"]
		for j in 4:
			var key=["trigger_click","grip_click","ax_button","by_button"][j]
			if h.is_button_pressed(key) or (j<2 and h.get_float(["trigger","grip"][j])>.65):
				state[names[j]]=true
	return state

func release_actions():
	for key in injected:Input.action_release(key)
	injected.clear()
	right_hand.grip(false)
	left_hand.grip(false)

func apply_buttons(state:Dictionary):
	var old=previous
	previous=state.duplicate()
	if state.has("guide") and not old.has("guide"):
		town.field_guide.toggle_book()
		release_actions()
		return
	if get_tree().paused or dark.visible or comfort.aiming:
		release_actions()
		return
	for key in ["answer_echo","burn_ward","recall_fire"]:
		if state.has(key) and not old.has(key):
			Input.action_press(key)
			injected[key]=true
		elif not state.has(key) and injected.erase(key):Input.action_release(key)
	left_hand.grip(state.has("burn_ward"))
	right_hand.grip(state.has("grab"))
	if not (state.has("grab") or state.has("use") or state.has("hill") or state.has("bridge")):return
	var id:String=town.choose_target()
	var grab=state.has("grab") and not old.has("grab") and pointed==id and id!=""
	if grab or (state.has("use") and not old.has("use")):
		if town.request_interaction(id):
			if grab:right_hand.carry(town.item_nodes[id])
			if not simulated:hands[1].trigger_haptic_pulse("haptic",0.,.35,.07,0.)
	elif id=="ring" and town.exploration.rite.available(town):
		for key in ["hill","bridge"]:
			if state.has(key) and not old.has(key):town.exploration.rite.turn(key=="hill")

func update_hands():
	left_hand.visible=tracked(hands[0])
	right_hand.visible=tracked(hands[1])
	var fires=town.survival.fires
	for i in 3:
		left_hand.flames[i].visible=fires.enabled and i<fires.count
	pointed=""
	right_hand.beam.hide()
	if not right_hand.visible or comfort.aiming or get_tree().paused:return
	var id:String=town.choose_target()
	if town.item_nodes.has(id) and right_hand.aim(town.player,town.item_nodes[id].global_position+Vector3.UP*.09):
		pointed=id

func _exit_tree():
	if head:release_actions()
	super._exit_tree()
