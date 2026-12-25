extends "res://addons/xr_system/rig.gd"
var town
var ritual

func create_hand(side):
	var hand=preload("res://scripts/characters/xr_palm.gd").new()
	hand.setup(side)
	return hand

func attach(host,simulation:bool):
	town=host
	var p=town.player
	name="PCVR"
	p.add_child(self)
	height=minf(p.capsule.height-.065,p.model.settings.camera_height+.08)
	if not start(simulation,ProjectSettings.get_setting("guideng/xr/render_scale",.9)):
		print("PCVR: OpenXR unavailable, using desktop first person.")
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
	# Keep the player's phase clock and controller hands, skip invisible body work.
	p.model.set_grounding(false)
	if p.face:p.face.set_process(false)
	var viewport=get_viewport()
	var slot=preload("res://scripts/characters/actor_detail.gd").VR_SLOT
	viewport.set_meta(slot,0)
	tree_exiting.connect(func():viewport.remove_meta(slot))
	p.camera=head
	hands[0].add_child(left_hand)
	hands[1].add_child(right_hand)
	left_hand.build(false)
	right_hand.build(true)
	setup_display()
	if not simulated:
		print("PCVR: views=",runtime.get_view_count()," use_xr=",get_viewport().use_xr," camera_current=",head.current)
	var valley=town.get_node("Valley")
	if valley.terrain:valley.terrain.clipmap_target=head
	process_physics_priority=-40
	process_mode=Node.PROCESS_MODE_ALWAYS

func _input(event):
	if simulated and ritual and ritual.page.visible:
		ritual.sim_input(event)
		get_viewport().set_input_as_handled()
		return
	# A SubViewport without a container does not receive desktop events.
	if simulated and head and event.is_action_pressed("field_guide"):
		town.field_guide.toggle_book()
		get_viewport().set_input_as_handled()

func _physics_process(_dt):
	if not head:return
	if book.close.visible!=town.field_guide.opened:book.set_open(town.field_guide.opened)
	if not refresh_focus():
		if ritual:ritual.lost_focus()
		book.armed=false
		book.dragging=false
		release_actions()
		ready_hands.fill(false)
		blocked=true
		axis=Vector2.ZERO
		comfort.cancel()
		return
	if not simulated:
		var buttons=read_buttons()
		if blocked:
			previous=buttons.duplicate()
			blocked=false
		update_hands()
		apply_buttons(buttons)
		if ritual:ritual.motion(buttons,_dt)
	if get_tree().paused:
		axis=Vector2.ZERO
		comfort.cancel()
		return
	if not simulated:locomotion(_dt)
	if simulated:
		head.rotation=Vector3(town.player.orbit_pitch,town.player.orbit_yaw,0.)
		pose_mock_hands()
		update_hands()

var book
var wait_trigger:=false

func setup_display():
	book=load("res://addons/xr_system/panel.gd").new()
	add_child(book)
	book.install(self,town.field_guide.get_parent())
	book.dismiss.connect(close_book)

func close_book():
	if town.field_guide.opened and focused:
		wait_trigger=true
		town.field_guide.toggle_book()
		book.set_open(false)

var comfort
var dark:MeshInstance3D
var calibrating:=false
var blink:=0.

func setup_comfort():
	comfort=providers(town.player,town.player.body)
	dark=MeshInstance3D.new()
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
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
	var right=stick(hands[1])
	axis=comfort.walk(dt) if ready_hands[0] else Vector2.ZERO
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
		comfort.cancel()
		return
	if not ready_hands[1]:
		comfort.cancel()
		return
	var target:Vector3=comfort.steer(dt,right,p.is_on_floor())
	if comfort.aiming:axis=Vector2.ZERO
	if target.is_finite():
		p.reset_at(target)
		blink=.12
		dark.show()
		axis=Vector2.ZERO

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
	if wait_trigger:
		wait_trigger=state.has("use")
		state=state.duplicate()
		state.erase("use")
	var old=previous
	previous=state.duplicate()
	if ritual and ritual.page.visible:
		ritual.route(state,old)
		return
	if state.has("guide") and not old.has("guide"):
		town.field_guide.toggle_book()
		book.set_open(town.field_guide.opened)
		release_actions()
		return
	if book.close.visible:
		var held=state.has("grab") and tracked(hands[1])
		book.drag(hands[1],held,held and not old.has("grab"))
		release_actions()
		return
	if get_tree().paused or dark.visible or comfort.aiming:
		release_actions()
		return
	# Do not let a face button pressed with a world action also cast.
	var shortcut=ritual and state.size()==1 and not old.has("hill") and not old.has("bridge")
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
			if state.has(key) and not old.has(key):town.exploration.rite.turn(key=="hill",true)
	elif shortcut and (state.has("hill") or state.has("bridge")):
		if state.has("hill"):town.survival.skills.ring(town)
		else:town.survival.skills.open_paper(town)

func update_hands():
	for i in 2:gloves[i].visible=tracked(hands[i])
	left_hand.visible=tracked(hands[0])
	right_hand.visible=tracked(hands[1])
	var fires=town.survival.fires
	left_hand.wrist.display(fires,gloves[0].palm.position)
	pointed=""
	right_hand.beam.hide()
	if not right_hand.visible or comfort.aiming or get_tree().paused:return
	var id:String=town.choose_target()
	if town.item_nodes.has(id) and right_hand.aim(town.player,town.item_nodes[id].global_position+Vector3.UP*.09):
		pointed=id

func _exit_tree():
	if head:release_actions()
	super._exit_tree()
