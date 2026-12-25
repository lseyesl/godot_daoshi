extends Node
## PCVR presentation only. Recognition and spending remain on the shared page.
signal haptic_requested(side:int,strength:float,seconds:float)
var rig
var page
var props=preload("res://scripts/characters/ritual_props.gd").new()
var wrist=preload("wrist_bell.gd").new()
var touching:=false
var poised:=false
var age:=0.
var writing_mode:=false

func setup(origin,sheet):
	rig=origin
	page=sheet
	props.build(rig.left_hand,rig.right_hand)
	stop()

func pulse(side:int,strength:=.25,seconds:=.035):
	if not rig.focused or not rig.tracked(rig.hands[side]):return
	haptic_requested.emit(side,strength,seconds)
	if not rig.simulated:
		rig.hands[side].trigger_haptic_pulse("haptic",0.,strength,seconds,0.)

func begin(action):
	stop()
	if action=="bell":
		age=0.
		rig.gloves[0].hold(true)
		rig.gloves[0].attach_tool(props.bell)
		props.bell.show()
		pulse(0,.63,.055)
		set_process(true)
		return
	writing_mode=true
	rig.release_actions()
	rig.right_hand.beam.hide()
	rig.axis=Vector2.ZERO
	rig.comfort.cancel()
	rig.book.set_open(true,true)
	page.cursor=Vector2.INF
	rig.gloves[1].hold(true)
	rig.gloves[1].attach_tool(props.brush)
	props.brush.show()
	pulse(1)

func _process(dt):
	if get_tree().paused:return
	var before=age
	age+=dt
	if before<.115 and age>=.115:pulse(0,.21,.03)
	var swing=sin((age-.34)*TAU*3.25)*smoothstep(0.,.22,age)*(1.-smoothstep(.48,1.,age))
	props.tongue.rotation.x=-.9*swing
	if age>=1.06:stop()

func stop():
	wrist.reset()
	touching=false
	poised=false
	if props.bell.visible:rig.gloves[0].hold(false)
	if writing_mode:rig.gloves[1].hold(false)
	set_process(false)
	props.bell.hide()
	props.brush.hide()
	if writing_mode and is_instance_valid(rig.book):
		rig.book.set_open(false)
		rig.wait_trigger=true
	writing_mode=false

func finish(success):
	if success:pulse(1,.65,.085)
	stop()

func motion(state,dt):
	var hand=rig.hands[0]
	var skills=rig.town.survival.skills
	var offset=rig.head.to_local(hand.global_position)
	if not state.is_empty() or not rig.focused or not rig.ready_hands[0] or not rig.tracked(hand) \
		or get_tree().paused or rig.dark.visible or rig.comfort.aiming or skills.cooldown>0. \
		or not rig.axis.is_zero_approx() or rig.stick(hand)!=Vector2.ZERO or rig.stick(rig.hands[1])!=Vector2.ZERO \
		or hand.get_float("trigger")>.2 or hand.get_float("grip")>.2 or offset.z>-.18 or offset.y<-.38:
		wrist.reset()
		return
	if wrist.sample(-hand.basis.z,dt) and skills.available(rig.town):
		if rig.town.choose_target()=="ring" and rig.town.exploration.rite.available(rig.town):return
		skills.ring(rig.town)

func lost_focus():
	wrist.reset()
	touching=false
	poised=false
	if not writing_mode:return
	rig.book.dragging=false
	if not page.writing and not page.cursor.is_finite():return
	if page.writing:page.change(0)
	page.cursor=Vector2.INF
	page.queue_redraw()

func target(origin:Vector3,direction:Vector3)->Vector2:
	var screen=rig.book.screen
	var local:Vector3=screen.to_local(origin)
	var ray:Vector3=screen.global_basis.inverse()*direction
	if ray.z>=-.001 or local.z<=0.:return Vector2.INF
	var distance=-local.z/ray.z
	if distance>3.:return Vector2.INF
	return paper_point(origin+direction*distance)

func paper_point(world:Vector3)->Vector2:
	var screen=rig.book.screen
	var pixel:Vector2=screen.get_node("StaticBody3D").global_to_viewport(world)
	if not Rect2(Vector2.ZERO,page.size).has_point(pixel):return Vector2.INF
	return (pixel-page.origin())/page.zoom()

func stroke(point:Vector2,down:bool,pressed:bool):
	page.cursor=point
	page.queue_redraw()
	if not point.is_finite():
		if page.writing:page.change(0)
		return
	if pressed:page.start(point)
	if page.writing:
		page.pen=point
		var corner=page.next
		page.sample(point)
		if page.next!=corner and down:pulse(1,.12,.012)
		if not down:
			page.finish()
			if page.complete:pulse(1,.42,.048)

# Actual end of the tapered red mesh in brush-local metres.
const TIP=Vector3(0,-.165,0)

func contact()->bool:
	var screen=rig.book.screen
	var tip=props.brush.to_global(TIP)
	var depth=screen.to_local(tip).z
	var normal=screen.global_basis.z
	if depth<-.045 or props.brush.global_basis.y.dot(normal)<.35:
		if touching:lost_focus()
		poised=false
		return false
	if depth>.024:poised=true
	if touching and depth>.021:
		touching=false
		stroke(page.pen,false,false)
		return true
	if depth>.045:return false
	var point=paper_point(tip-normal*depth)
	var begin_stroke=not touching and poised and depth<=.006 and depth>=-.015 \
		and not page.complete and point.distance_to(page.GLYPHS[page.kind][0])<=24.
	if depth<=.006:poised=false
	if begin_stroke:
		touching=true
		pulse(1,.23,.02)
	stroke(point,touching,begin_stroke)
	if not page.writing:touching=false
	return true

func route(state,old):
	# Either hand can cancel if tracking on the other controller fails.
	if (state.has("bridge") and not old.has("bridge")) or (state.has("guide") and not old.has("guide")):
		page.close()
		return
	var hand=rig.hands[1]
	if not rig.tracked(hand) or (not rig.simulated and not rig.ready_hands[1]):
		lost_focus()
		return
	var grip=state.has("grab")
	rig.book.drag(hand,grip,grip and not old.has("grab"))
	if grip:
		touching=false
		poised=false
		if page.writing:page.change(0)
		page.cursor=Vector2.INF
		page.queue_redraw()
		return
	var down=state.has("use")
	if not down and not page.writing:
		if state.has("hill") and not old.has("hill"):
			poised=false
			page.change(1)
			pulse(1)
			return
		if state.has("recall_fire") and not old.has("recall_fire"):
			page.confirm()
			return
	if touching or (not down and not page.writing):
		if contact():return
	stroke(target(hand.global_position,-hand.global_basis.z),down,down and not old.has("use"))

func sim_input(event):
	if event.is_echo():return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("draw_sigil"):
		page.close()
	elif event is InputEventKey and event.pressed and not page.writing:
		if event.keycode==KEY_ENTER:page.confirm()
		elif event.keycode in [KEY_LEFT,KEY_RIGHT]:page.change(-1 if event.keycode==KEY_LEFT else 1)
	elif event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT):
		var point=target(rig.head.project_ray_origin(event.position),rig.head.project_ray_normal(event.position))
		var click=event is InputEventMouseButton
		stroke(point,event.pressed if click else page.writing,click and event.pressed)
