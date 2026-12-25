extends SceneTree
## Run with -- --xr-sim [optional screenshot directory].
var xr
var page
var a
var t
var failures=0
func _initialize():call_deferred("run")

func check(ok,label):
	if not ok:
		push_error(label)
		failures+=1

func press(side,key,down):
	xr.mock_trackers[side].set_input(key,down)
	xr.apply_buttons(xr.read_buttons())

func tap(side,key):
	press(side,key,true)
	press(side,key,false)

func aim(point):
	var screen=xr.book.screen
	var pixel=page.origin()+point*page.zoom()
	var local=(pixel/screen.viewport_size-Vector2(.5,.5))*screen.screen_size
	xr.hands[1].look_at(screen.to_global(Vector3(local.x,-local.y,0)))
	xr.apply_buttons(xr.read_buttons())

func write():
	var path=page.GLYPHS[page.kind]
	aim(path[0])
	press(1,"trigger_click",true)
	for i in range(1,path.size()):
		for n in range(1,7):aim(path[i-1].lerp(path[i],n/6.))
	press(1,"trigger_click",false)
	check(page.complete,"continuous stroke "+str(page.kind)+" "+page.note)

func move_tip(point,depth):
	var screen=xr.book.screen
	var pixel=page.origin()+point*page.zoom()
	var local=(pixel/screen.viewport_size-Vector2(.5,.5))*screen.screen_size
	var hand=xr.hands[1]
	hand.global_basis=screen.global_basis.rotated(screen.global_basis.y,.52)
	var tip=xr.ritual.props.brush.to_global(xr.ritual.TIP)
	hand.global_position+=screen.to_global(Vector3(local.x,-local.y,depth))-tip
	xr.mock_trackers[1].set_pose(&"aim",hand.transform,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	xr.apply_buttons(xr.read_buttons())

func paint():
	var path=page.GLYPHS[page.kind]
	move_tip(path[0],.04)
	move_tip(path[0],.001)
	check(page.writing and xr.ritual.touching,"touch start")
	for i in range(1,path.size()):
		for n in range(1,9):move_tip(path[i-1].lerp(path[i],n/8.),.002)
		if i==2 and page.kind==0 and not t.clock.is_night():await shot("touch")
	check(page.writing and not page.complete,"wait for lift")
	move_tip(path[-1],.033)
	check(page.complete,"lift "+str(page.kind)+" "+page.note)

func wave(angle,rate=60):
	var base=xr.head.basis
	for i in range(rate/4):
		xr.hands[0].basis=base
		xr.ritual.motion(xr.read_buttons(),1./rate)
	var frames=roundi(.125*rate)
	for i in range(2*frames+1):
		xr.hands[0].basis=base*Basis(Vector3.RIGHT,angle*(1.-absf(float(i-frames)/frames)))
		xr.ritual.motion(xr.read_buttons(),1./rate)

func shot(name):
	var args=OS.get_cmdline_user_args()
	if args.size()<2:return
	for i in 3:
		await process_frame
		RenderingServer.force_draw()
	assert(root.get_texture().get_image().save_png(args[1].path_join(name+".png"))==OK)

func lamps(lit,lent):
	xr.update_hands()
	var wrist=xr.left_hand.wrist
	check(wrist.is_visible_in_tree() and wrist.position==xr.gloves[0].palm.position,"wrist anchor")
	check(wrist.ink.get_shader_parameter("lit")==lit and wrist.ink.get_shader_parameter("lent")==lent,"wrist fire states")

func test_wrist(fires):
	var saved=fires.snapshot()
	paused=true
	lamps(3,0)
	check(fires.spend_for_sigil(),"spend one fire")
	lamps(2,0)
	fires.cancel(false)
	check(fires.answer("test",true,2.1,true),"lend one fire")
	lamps(1,1)
	await shot("loan")
	fires.recall()
	lamps(2,0)
	for id in ["a","b"]:
		fires.cancel(false)
		check(fires.answer(id,true,2.1),"spend remaining fires")
	lamps(0,0)
	await shot("empty")
	fires.enabled=false
	xr.update_hands()
	check(not xr.left_hand.wrist.visible,"hide disabled fire")
	fires.enabled=true
	check(fires.restore(saved),"restore fires")
	fires.cancel(false)
	paused=false
	lamps(3,0)

func run():
	if OS.get_cmdline_user_args().size()>1:RenderingServer.render_loop_enabled=false
	t=load("res://scenes/main.tscn").instantiate()
	t.capture_mouse=false
	root.add_child(t)
	for i in 32:await physics_frame
	xr=t.player.xr
	assert(xr and xr.simulated)
	a=t.survival.skills
	page=a.page
	var fires=t.survival.fires
	var pulses=[]
	xr.ritual.haptic_requested.connect(func(side,strength,seconds):pulses.append([side,strength,seconds]))
	var props=xr.ritual.props
	assert(t.player.is_on_floor() and xr.read_buttons().is_empty())
	t.clock.hour=12.
	var facts=t.facts()
	await shot("idle")
	await test_wrist(fires)
	wave(.09)
	check(a.cooldown==0.,"tremor ignored")
	check(pulses.is_empty(),"no tremor haptics")
	var rest=xr.hands[0].transform
	xr.hands[0].position.y-=.55
	wave(.55)
	check(a.cooldown==0.,"walking arm ignored")
	xr.hands[0].transform=rest
	xr.axis=Vector2.UP
	wave(.55)
	check(a.cooldown==0.,"movement ignored")
	xr.axis=Vector2.ZERO
	for hz in [60,90,120]:
		wave(.55,hz)
		check(a.cooldown>0. and props.bell.visible,"wrist ring "+str(hz))
		check(pulses.pop_back()==[0,.63,.055],"single strike pulse")
		var cd=a.cooldown
		a.cooldown-=.1
		wave(.55,hz)
		check(a.cooldown<cd,"no repeat")
		a.clear()
	press(1,"ax_button",true)
	check(props.bell.visible and a.cooldown>0. and not t.exploration.rite.active(),"direct bell")
	check(xr.gloves[0].holding and xr.gloves[0].palm.get_bone_count()==18,"Shen bell grip")
	await shot("bell")
	if OS.get_cmdline_user_args().size()>1:
		a.advance(t,2.2)
		xr.ritual._process(2.2)
	else:
		for i in 132:await physics_frame
	xr.apply_buttons(xr.read_buttons())
	check(a.cooldown<=0. and not props.bell.visible and t.facts()==facts,"no held repeat or story progress")
	press(1,"ax_button",false)
	tap(1,"by_button")
	check(paused and page.visible and props.brush.visible and not xr.book.pointer.enabled,"open")
	var screen=xr.book.screen
	check(not xr.gloves[0].holding and xr.gloves[1].holding,"release bell and grip pen")
	var fixed=screen.global_transform
	check(absf(xr.head.to_local(fixed.origin).z+.6)<.001,"within reach")
	var hand_rest=xr.hands[1].transform
	wave(.55)
	check(a.cooldown==0.,"writing blocks wrist")
	var start=page.GLYPHS[0][0]
	move_tip(start,.001)
	check(not page.writing,"unarmed contact")
	move_tip(start,.04)
	move_tip(Vector2.ZERO,.001)
	move_tip(start,.001)
	check(not page.writing,"outside start and sliding onto red dot")
	move_tip(start,.04)
	move_tip(start,.001)
	move_tip(start,-.07)
	check(not page.writing and not page.complete,"through paper")
	move_tip(start,.04)
	move_tip(start,.001)
	xr.ritual.lost_focus()
	move_tip(start,.001)
	check(not page.writing,"tracking recovery")
	for k in 3:
		pulses.clear()
		await paint()
		check(pulses.size()==page.GLYPHS[k].size() and pulses.front()==[1,.23,.02] and pulses.back()==[1,.42,.048],"contact, corners and lift feedback")
		tap(1,"ax_button")
	xr.pose_mock_hands()
	xr.hands[1].transform=hand_rest
	xr.head.rotate_y(.5)
	await process_frame
	check(fixed.is_equal_approx(screen.global_transform),"fixed in world")
	xr.head.rotate_y(-.5)
	press(1,"grip_click",true)
	xr.hands[1].position.x+=.09
	xr.apply_buttons(xr.read_buttons())
	press(1,"grip_click",false)
	check(absf(screen.global_position.distance_to(fixed.origin)-.09)<.001,"drag")
	aim(page.GLYPHS[0][0])
	press(1,"trigger_click",true)
	aim(page.GLYPHS[0][-1])
	press(1,"trigger_click",false)
	check(not page.complete,"shortcut rejected")
	write()
	await shot("paper")
	tap(0,"ax_button")
	check(paused and page.visible and fires.count==3 and page.note.contains("白昼"),"free practice")
	for k in [1,2,0]:
		tap(1,"ax_button")
		check(page.kind==k,"change glyph")
		write()
	aim(page.GLYPHS[0][0])
	press(1,"trigger_click",true)
	xr.ritual.lost_focus()
	check(not page.writing and not page.complete,"tracking loss")
	press(1,"trigger_click",false)
	tap(1,"by_button")
	check(not paused and fires.count==3 and not screen.top_level and not props.brush.visible,"cancel")
	t.clock.hour=22.
	t.on_phase_changed(true)
	tap(1,"by_button")
	await paint()
	move_tip(Vector2(544,248),.09)
	await shot("confirm")
	check(fires.count==3 and a.timers[0]==0.,"no automatic cost")
	press(0,"ax_button",true)
	check(pulses.back()==[1,.65,.085],"cast feedback")
	check(not paused and a.timers[0]>0. and fires.count==2,"explicit cast")
	xr.apply_buttons(xr.read_buttons())
	check(not Input.is_action_pressed("recall_fire") and fires.count==2,"no recall leakage")
	press(0,"ax_button",false)
	tap(1,"by_button")
	write()
	tap(0,"ax_button")
	check(paused and fires.count==2,"active effect protected")
	tap(1,"by_button")
	a.timers[0]=0.
	fires.cancel(false)
	check(fires.answer("test",true,2.1,true),"loan fixture")
	tap(1,"by_button")
	write()
	tap(0,"ax_button")
	check(paused and fires.count==1 and fires.loans==["test"],"last fire and loan protected")
	tap(0,"by_button")
	check(not paused and not t.field_guide.opened,"left cancel")
	fires.recall()
	press(1,"grip_click",true)
	tap(1,"by_button")
	press(1,"grip_click",false)
	check(not paused and not page.visible,"no shortcut while grabbing")
	xr.dark.show()
	tap(1,"ax_button")
	xr.dark.hide()
	check(not props.bell.visible,"no bell while blacked out")
	t.exploration.focus="ledger"
	tap(1,"by_button")
	tap(1,"ax_button")
	check(not paused and a.cooldown==0.,"story priority")
	t.exploration.focus=""
	tap(0,"by_button")
	tap(1,"by_button")
	check(t.field_guide.opened and not page.visible,"book priority")
	tap(0,"by_button")
	check(not paused and not t.player.model.skeleton.get_node("ShenDrape").active,"cleanup")
	print("XR ritual failures ",failures)
	t.queue_free()
	for i in 6:await process_frame
	OS.delay_msec(350)
	quit(int(failures>0))
