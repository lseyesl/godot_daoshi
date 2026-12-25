extends SceneTree
const UPHILL=[[-23.33,-8.22],[-25.6,-8.55],[-28,-9],[-28.05,-11.35]]
const LANE=[[-28,-9],[-29.05,-3.5],[-30,1],[-26.65,3.4],[-23,6],[-21.94,7.88]]
const SOUTH=[[-21.94,7.88],[-21.2,5.47],[-17.1,4.2],[-13,3],[-12.83,6.67]]
var t
var strand
var p
var failed=false
var captures=""
var movie=false
var reverse_order=false
var start
func verify(value,reason):
	if not value:fail(reason)

func snap(name):
	if failed or captures=="":return
	for i in 2:
		await process_frame
		RenderingServer.force_draw(true)
	root.get_texture().get_image().save_png(captures.path_join(name+".png"))

func turn(angle,pitch,frames=34):
	if failed:return
	var initial=p.orbit_yaw
	var old=p.orbit_pitch
	for i in frames:
		var f=smoothstep(0.,1.,(i+1.)/frames)
		p.orbit_yaw=lerp_angle(initial,angle,f)
		p.orbit_pitch=lerpf(old,pitch,f)
		await physics_frame
	await wait_frames(6)

func face(id,angle,pitch=-.17,frames=34):
	await turn(t.dwellings.homes[id].global_rotation.y+PI+angle,pitch,frames)
func _initialize():call_deferred("run")
func wait_frames(n):
	for j in n:await physics_frame
func point(id,x,z):
	var v=t.dwellings.homes[id].to_global(Vector3(x,0,z))
	return [v.x,v.z]
func fail(reason):
	if failed:return
	push_error(str(reason)+" at "+str(p.global_position)+" target "+t.choose_target())
	failed=true
func walk(points):
	if failed:return
	var first=Vector2(points[0][0]-p.position.x,points[0][1]-p.position.z)
	if first.length()>.15:
		await turn(atan2(-first.x,-first.y),-.31,clampi(roundi(absf(angle_difference(p.orbit_yaw,atan2(-first.x,-first.y)))*20.),4,62))
	if movie and len(points)>2:Input.action_press("run")
	Input.action_press("move_forward")
	for dest in points:
		for i in 370:
			var d=Vector2(dest[0]-p.position.x,dest[1]-p.position.z)
			if d.length()<.086:break
			p.orbit_yaw=atan2(-d.x,-d.y)
			await physics_frame
			if i==369:
				for j in p.get_slide_collision_count():print(p.get_slide_collision(j).get_collider().get_path())
				fail("blocked "+str(dest))
				return
	Input.action_release("run")
	Input.action_release("move_forward")
	await wait_frames(10)
func use(id,what):
	if failed:return
	var key="home/%d/%s"%[id,what]
	if t.choose_target()!=key:
		fail("not available "+key)
		return
	if reverse_order:
		for pressed in [true,false]:
			var button=InputEventJoypadButton.new()
			button.button_index=JOY_BUTTON_X
			button.pressed=pressed
			Input.parse_input_event(button)
			await wait_frames(3)
		verify(t.using_gamepad,"joypad")
	elif not movie and not captures:
		for pressed in [true,false]:
			var event=InputEventKey.new()
			event.keycode=KEY_E
			event.physical_keycode=KEY_E
			event.pressed=pressed
			Input.parse_input_event(event)
			await wait_frames(3)
		verify(not t.using_gamepad,"keyboard")
	elif not t.request_interaction(key):fail(key)
	print("USE ",key," ",p.global_position," state ",strand.stage," bits ",strand.bits," frame ",Engine.get_physics_frames()-start)
	await wait_frames(24)
func enter(id):
	var h=t.dwellings.homes[id]
	await walk([point(id,h.entry,-1.2)])
	if not h.opened:await use(id,"door")
	await walk([point(id,h.entry,1.25)])
func leave(id):
	var h=t.dwellings.homes[id]
	await walk([point(id,h.entry,1.25)])
	if not h.opened:await use(id,"door")
	await walk([point(id,h.entry,-1.17)])
func trace(id):
	var h=t.dwellings.homes[id]
	if h.loft:
		await walk([point(id,h.width*.5-1.78,h.depth-1.)])
	else:await walk([point(id,h.width*.5-1.38,h.depth-1.55)])
	await face(id,.41 if id==9 else .68,-.31 if id==10 else -.14)
	await use(id,"trace")
	await wait_frames(82 if movie else 8)
func reverse(points):
	var result=points.duplicate()
	result.reverse()
	return result
func branch(id):
	await enter(id)
	await trace(id)
	if id==10:
		await snap("cradle")
		var desk=t.dwellings.homes[10].content.desk
		await walk([point(10,desk.x+.48,desk.z-.84)])
		await face(10,-.4,-.28)
		await use(10,"lamp")
		verify(strand.bits&1,"darkness")
		verify("棉絮落了" in t.echo_caption.text,"cotton feedback")
		await snap("cotton")
	else:
		await snap("thread")
		var house=t.dwellings.homes[12]
		await walk([point(12,-house.width*.5+1.,house.depth*.5)])
		await face(12,-1.57)
		await use(12,"window")
		verify(strand.bits&2,"wind")
		verify("窗外没有风" in t.echo_caption.text,"window feedback")
		if not movie:
			verify(strand.cord.swatch.visible and strand.cord.drift>0.,"fabric leaves frame")
			await wait_frames(48)
		await snap("window")
	await wait_frames(95 if movie else 15)
	if id==12 and not movie:
		await wait_frames(50)
		verify(not strand.cord.swatch.visible,"fabric gathered")
	await leave(id)

func run():
	var args=OS.get_cmdline_user_args()
	movie="movie" in args
	reverse_order="reverse" in args
	if args and args[0].begins_with("/"):captures=args[0]
	t=load("res://scenes/systems/campaign.tscn" if "campaign" in args else "res://scenes/red_thread.tscn").instantiate()
	t.capture_mouse=false
	root.add_child(t)
	current_scene=t
	p=t.player
	strand=t.thread
	if "campaign" in args:
		# Isolated house circuit starts at the same doorway as its F6 counterpart.
		var h=t.dwellings.homes[9]
		p.reset_at(h.to_global(Vector3(h.entry,.28,1.64)))
		p.orbit_yaw=h.global_rotation.y+PI+.16
		p.orbit_pitch=-.23
		p.update_camera()
	start=Engine.get_physics_frames()
	if movie:
		p.camera.far=19.
		root.msaa_3d=Viewport.MSAA_DISABLED
		root.scaling_3d_scale=.65
		t.sky_light.shadow_enabled=false
	await wait_frames(55)
	# Headless fixed-time runs can outrun threaded loading on the first frame.
	var deadline=Time.get_ticks_msec()+15000
	while not t.dwellings.homes[9].content and Time.get_ticks_msec()<deadline:
		await physics_frame
	if not t.dwellings.homes[9].content:
		fail("starting room did not load")
		quit(1)
		return
	await snap("start")
	verify(strand.stage==0 and not t.clock.is_night() and not strand.echo and not strand.loom.playing,"quiet start")
	verify(not t.request_interaction("home/22/trace"),"remote trace")
	if "early" in args:
		await leave(9)
		await walk(UPHILL)
		await enter(22)
		await trace(22)
		verify(strand.stage==0 and not strand.echo and not strand.loom.playing,"premature loom")
		await leave(22)
		await walk(reverse(UPHILL))
		await enter(9)
	await trace(9)
	if reverse_order:
		await use(9,"trace")
		verify(strand.stage==1,"first repeat")
	verify(strand.stage==1 and strand.loom.playing and not strand.echo,"open debt")
	verify(strand.loom.get_parent()==t.dwellings.homes[22] and strand.loom.global_position.distance_to(p.global_position)<strand.loom.max_distance,"loom location")
	await snap("drawer")
	await leave(9)
	await walk(UPHILL.slice(0,1))
	await turn(1.41,-.24)
	await snap("lane")
	await walk(UPHILL.slice(1))
	await face(22,0)
	await snap("entrance")
	await enter(22)
	verify(not strand.loom.playing,"silence")
	await trace(22)
	verify(strand.stage==2 and t.clock.is_night() and strand.echo!=null,"window cue")
	verify(strand.knock.get_parent()==t.dwellings.homes[22] and strand.knock.global_position.distance_to(strand.echo.global_position)<2.,"knock at window")
	await snap("loom")
	if not reverse_order:
		await face(22,-1.58,-.035,65)
		await wait_frames(53)
		await snap("woman")
		verify(strand.saw,"see woman")
		await face(22,-.04)
		await wait_frames(10)
		verify(not is_instance_valid(strand.echo),"look away")
	await leave(22)
	verify(not is_instance_valid(strand.echo),"exit without ghost")
	await walk(LANE.slice(0,2))
	await snap("hill")
	await walk(LANE.slice(2))
	if reverse_order:
		await walk(SOUTH)
		await branch(12)
		await walk(reverse(SOUTH))
		await branch(10)
	else:
		await branch(10)
		await walk(SOUTH)
		await branch(12)
		await walk(reverse(SOUTH))
	verify(strand.stage==3 and strand.bits==3,"joined")
	verify("以母寿" not in t.journal.text,"no premature inscription")
	await walk(reverse(LANE).slice(0,3))
	verify(strand.cord.pulling and strand.cord.wound>0. and strand.cord.returning.visible,"return knot")
	await snap("return")
	if not movie:
		await wait_frames(70)
		var resting=strand.cord.wound
		await wait_frames(20)
		verify(is_equal_approx(resting,strand.cord.wound),"knot waits for player")
	await walk(reverse(LANE).slice(3))
	verify(not strand.cord.returning.visible,"knot reached loom")
	await enter(22)
	await trace(22)
	verify(strand.stage==4,"return loom")
	verify("以母寿" in t.echo_caption.text,"inscription at loom")
	if not movie:
		await wait_frames(175)
		verify("朱印" in t.echo_caption.text and strand.cord.folded.is_visible_in_tree(),"seal reveal")
	elif captures!="":await wait_frames(178)
	await snap("woven")
	await wait_frames(70 if movie else 0)
	await leave(22)
	await walk(reverse(UPHILL))
	await enter(9)
	await trace(9)
	verify(strand.stage==5 and strand.cord.wrist.visible,"sleeve")
	verify(strand.loom.global_position.distance_to(p.global_position)<.4,"last sound moves to sleeve")
	if not movie:
		verify("送药人" not in t.echo_caption.text,"wrist before caption")
	await snap("sleeve")
	await face(9,.95,-.60,55)
	await wait_frames(112)
	verify("送药人" in t.echo_caption.text,"delayed ledger line")
	await snap("end")
	if captures!="":
		var guide=InputEventAction.new()
		guide.action="field_guide"
		guide.pressed=true
		Input.parse_input_event(guide)
		await process_frame
		await snap("journal")
		verify(paused and t.field_guide.opened,"journal pause")
		guide.pressed=false
		Input.parse_input_event(guide)
		await process_frame
		guide.pressed=true
		Input.parse_input_event(guide)
		await process_frame
		verify(not paused,"journal resume")
	print("Walk seconds ",(Engine.get_physics_frames()-start)/60.," reverse ",reverse_order)
	if not movie and not failed:
		var path="user://red-walk-%s.save"%OS.get_process_id()
		verify(t.save_game(path)==OK and t.load_game(path) and strand.stage==5,"save restore")
		verify(strand.cord.wrist.visible and not strand.echo and not strand.loom.playing,"quiet after restore")
		var state=preload("res://addons/story_runtime/state.gd").new()
		verify(state.load_game(path),"read file")
		state.run.thread=[3,0,0,false]
		verify(state.save_game(path)==OK and not t.load_game(path) and strand.stage==5,"reject invalid state")
		DirAccess.remove_absolute(path)
		if "early" in args:
			Input.action_press("restart")
			await physics_frame
			await physics_frame
			Input.action_release("restart")
			await wait_frames(45)
			t=current_scene
			strand=t.thread
			p=t.player
			verify(strand.stage==0 and strand.bits==0 and not strand.saw and not strand.echo and not strand.cord.wrist.visible,"restart")
			print("Restart checked")
	print("RED WALK ","FAIL" if failed else "PASS")
	t.queue_free()
	await process_frame
	OS.delay_msec(500)
	quit(int(failed))
