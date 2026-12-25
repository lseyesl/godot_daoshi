extends SceneTree

var t
var p
var e
var beats=[]
var failures=0
var output=""

func _initialize():run.call_deferred()

func check(ok,why):
	if not ok:
		failures+=1
		push_error(str([why,beats,p.global_position,e.phase,e.contacts,e.quiet,t.exploration.focus]))

func frames(count):
	for i in count:await physics_frame

func walk(count):
	Input.action_press("move_forward")
	await frames(count)
	Input.action_release("move_forward")

func start(hour,z=30.,yaw=0.):
	t.clock.hour=hour
	t.set_apparitions_night(t.clock.is_night())
	p.reset_at(Vector3(2.,.09,z))
	p.orbit_yaw=yaw
	p.model.rotation.y=PI+yaw
	p.update_camera()
	await frames(15)

func turn(yaw):
	var amount=angle_difference(p.orbit_yaw,yaw)
	var frames_to_turn=ceili(absf(amount)*16.)
	for i in frames_to_turn:
		p.rotate_camera(Vector2(-amount/frames_to_turn,0.))
		await physics_frame

func snap(id):
	if output.is_empty():return
	RenderingServer.force_draw(false)
	RenderingServer.force_draw(false)
	check(root.get_texture().get_image().save_png(output+"/"+id+".png")==OK,"capture")

func run():
	var args=OS.get_cmdline_user_args()
	if args:
		output=args[0]
		DirAccess.make_dir_recursive_absolute(output)
	t=load("res://scenes/main.tscn").instantiate()
	t.capture_mouse=false
	root.add_child(t)
	await frames(8)
	p=t.player
	e=t.extra_step
	if not e:
		push_error("missing event")
		quit(1)
		return
	e.cue.connect(func(k):beats.append(k);print("BEAT ",k," ",p.global_position," at ",Engine.get_physics_frames()))
	print("spawn ",p.global_position," ",t.clock.hour," walk ",t.walk.global_position)
	if not output.is_empty():
		for layer in t.find_children("*","CanvasLayer",true,false):layer.hide()
	await start(17.5)
	await walk(178)
	check(beats.is_empty(),"no moving cue")
	await frames(58)
	check(beats==[&"extra"] and t.state.run.get(e.DAY,false) and not e.echo,"day sound only")
	await walk(42)
	await frames(52)
	check(beats.size()==1,"no repeat")
	beats.clear()
	await start(20.)
	await walk(178)
	await frames(62)
	check(beats==[&"extra"],"first night stop")
	await snap("01-stop")
	await walk(146)
	await frames(72)
	check(beats.has(&"rear"),"rear staged")
	await turn(PI)
	await frames(24)
	check(beats.has(&"noticed"),"rear seen")
	await snap("02-rear")
	await turn(PI*.5)
	await frames(40)
	check(beats.has(&"front"),"swap")
	await turn(PI)
	await frames(10)
	await snap("03-empty")
	await turn(0.)
	await frames(24)
	check(beats.has(&"confronted"),"front seen")
	await snap("04-front")
	await turn(PI*.5)
	await frames(20)
	check(t.state.run.get(e.NIGHT,false) and not e.active() and e.echo and not e.echo.visible,"finished")
	if output.is_empty():await edge_cases()
	t.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("Extra step failures ",failures)
	quit(int(failures>0))

func edge_cases():
	var path="user://extra-step-test-%d.save"%Time.get_ticks_usec()
	check(t.save_game(path)==OK,"save completed")
	t.inner.return_to_gate(t)
	check(not t.state.run.has(e.NIGHT) and not t.state.run.has(e.DAY),"new cycle")
	check(t.load_game(path) and t.state.run.get(e.NIGHT,false) and t.state.run.get(e.DAY,false),"restore markers")
	beats.clear()
	await start(20.)
	await walk(200)
	await frames(55)
	check(beats.is_empty(),"night once per run")
	t.inner.return_to_gate(t)
	await start(20.)
	Input.action_press("run")
	await walk(295)
	Input.action_release("run")
	await frames(45)
	check(beats.is_empty(),"pass through")
	await start(20.,18.,PI)
	await walk(185)
	await frames(12)
	await walk(21)
	check(beats.is_empty(),"moving interrupts timer")
	await frames(62)
	check(beats==[&"extra"],"reverse approach")
	await walk(150)
	p.orbit_yaw=0.
	await frames(74)
	check(e.phase==e.Phase.WAIT_REAR and not e.echo.visible,"no pop-in under gaze")
	p.orbit_yaw=PI
	await frames(22)
	check(e.phase==e.Phase.REAR and e.echo.visible,"reverse staging")
	check(t.save_game(path)==OK and t.load_game(path),"reload during performance")
	check(not e.active() and not e.echo.visible and not t.state.run.has(e.NIGHT),"rollback live effects")
	await start(20.)
	await walk(185)
	await frames(60)
	check(e.active(),"retry")
	t.clock.cue_remaining=1.
	await frames(2)
	check(not e.active() and not e.voice.playing,"priority")
	await frames(260)
	await walk(180)
	await frames(55)
	check(e.active(),"cooldown elapsed")
	t.clock.hour=5.9999
	await frames(3)
	check(not e.active() and not e.echo.visible and not t.state.run.has(e.NIGHT),"dawn")
	await start(20.)
	await frames(680)
	await walk(180)
	await frames(55)
	check(e.active(),"reentry")
	Input.action_press("run")
	await walk(260)
	Input.action_release("run")
	check(not e.active() and not e.echo.visible and not e.voice.playing,"left gate")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
