extends SceneTree
## Deterministic first-person review. Run with --write-movie and --fixed-fps 24.
const FPS=24
const PLAN={"intruder":[36,18.6],"window":[36,8.5],"lodging":[7,11.5],"bed":[36,13.],"feast":[26,16.5],"echo":[28,10.5]}
var t
var p
var h
var a
var e
var d
var id:String
var start:=0
var failed:=false
var success:=false
var distance:=0.
var left:=true
var elapsed:=0.

func _initialize():call_deferred("run")

func run():
	seed(673)
	t=load("res://scenes/main.tscn").instantiate()
	t.capture_mouse=false
	root.add_child(t)
	t.set_physics_process(false)
	t.clock.hour=22.
	t.set_apparitions_night(true)
	t.arrived=true
	t.score.set_physics_process(false)
	t.score.silence()
	t.dwellings.resources[t.dwellings.ROOM]=load(t.dwellings.ROOM)
	t.sky_light.shadow_enabled=false
	t.town_environment.glow_enabled=false
	for layer in t.find_children("*","CanvasLayer",true,false):layer.hide()
	p=t.player
	p.set_first_person(true)
	p.set_physics_process(false)
	p.set_process(false)
	p.camera.far=11.
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.scaling_3d_scale=.69
	a=t.horror_audio
	e=a.events
	d=e.director
	d.started.connect(func(track,room):
		print("START ",track," lot ",room," at ",elapsed)
		if track!=id:failed=true)
	d.ended.connect(func(track,ok):
		success=ok
		print("END ",track," ",ok," at ",elapsed))
	a.sound.sounded.connect(func(key,_point):print("SOUND ",id," ",elapsed," ",key))
	var args=OS.get_cmdline_user_args()
	for key in args:
		if not PLAN.has(key):
			push_error("Unknown track "+key)
			failed=true
	for key in PLAN:
		if not args.is_empty() and key not in args:continue
		id=key
		await film()
	t.queue_free()
	await process_frame
	quit(int(failed))

func film():
	h=t.dwellings.homes[PLAN[id][0]]
	t.clock.hour=14. if id=="echo" else 22.
	t.set_apparitions_night(t.clock.is_night())
	t.state.run.erase("house_events")
	t.dwellings.inside=0
	h.set_open(false,true)
	h.set_window(false,true)
	p.reset_at(h.to_global(Vector3(h.entry,.21,-1.18)))
	p.orbit_yaw=h.global_rotation.y+PI
	p.orbit_pitch=-.13
	p.update_camera()
	t.dwellings.advance(t)
	h.content.illuminate(true)
	t.update_hillside_lighting()
	t.sky_light.shadow_enabled=false
	t.town_environment.glow_enabled=false
	t.discovery.silence(t)
	a.reset(t)
	e.night=t.clock.is_night()
	if id!="feast":h.set_open(true,true)
	var pool=e.choices(h,id=="feast")
	h.set_open(false,true)
	print("POOL ",pool.keys())
	if not pool.has(id):
		push_error("Room no longer supports "+id)
		failed=true
		return
	var sample=RandomNumberGenerator.new()
	for n in 1000:
		sample.seed=n
		if sample.randf()<(d.night_chance if e.night else d.day_chance) and pool.keys()[sample.randi_range(0,pool.size()-1)]==id:
			d.rng.seed=n
			break
	success=false
	elapsed=0.
	distance=0.
	for i in 4:await process_frame
	start=Engine.get_process_frames()
	print("FILM ",id," ",start," ",Time.get_ticks_msec())
	var duration=PLAN[id][1]
	var opening=3.85 if id=="feast" else .74
	for frame in roundi(duration*FPS):
		elapsed=float(frame)/FPS
		if elapsed>=opening and elapsed-1./FPS<opening:
			if not t.dwellings.use(t,"home/%d/door"%h.lot):failed=true
		view(elapsed)
		var loc=h.to_local(p.global_position)
		if frame%FPS==0:print("FRAME ",id," ",frame," ",loc," ",Time.get_ticks_msec()," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		t.dwellings.advance(t)
		a.advance(t,1./FPS)
		t.soundscape.mixer.advance(p.global_position+Vector3.UP*1.4,float(not t.clock.is_night()),1./FPS,float(t.dwellings.inside!=0))
		await process_frame
	if not success:failed=true
	print("CUT ",id," ",Engine.get_process_frames()," ",success)

# Keep the in-game collision sweep and floor-dependent footsteps, independently
# of scripted head turns. Do not inject sound effects or advance individual cues.
func _physics_process(dt):
	if not h:return false
	var go=4.25 if id=="feast" else 1.15
	var stop={"intruder":2.35,"window":2.4,"echo":3.3,"bed":4.90,"lodging":2.95,"feast":4.1}[id]
	var loc=h.to_local(p.global_position)
	var velocity=Vector3.ZERO
	if elapsed>=go and loc.z<stop:
		var speed=1.22
		if id=="bed" and loc.z>1.7 and elapsed<6.1:speed=0.
		if id=="window":speed=1.58
		velocity.z=minf(speed,(stop-loc.z)/dt)
		if id=="bed" and loc.z>1.15:velocity.x=clampf(.32-loc.x,-.55,.55)
	var before=p.global_position
	p.velocity=h.global_basis*velocity
	p.velocity.y=-1.1
	p.move_and_slide()
	distance+=before.distance_to(p.global_position)
	if distance>.56:
		distance-=.56
		p.foot_contact.emit("left" if left else "right")
		p.play_step(false)
		left=not left
	return false

func view(s):
	var yaw=0.
	var pitch=-.13
	match id:
		"intruder":
			yaw=-3.14*smoothstep(2.12,3.54,s)+1.4*smoothstep(6.,7.9,s)-1.27*smoothstep(8.15,9.4,s)+2.46*smoothstep(10.55,12.,s)-2.84*smoothstep(13.5,15.35,s)+.4*smoothstep(16.,17.,s)
			pitch+=.62*smoothstep(4.3,6.1,s)-.78*smoothstep(6.7,8.6,s)+.19*smoothstep(9.,10.6,s)
		"window":
			yaw=-1.32*smoothstep(1.3,3.1,s)-.12*smoothstep(4.,5.,s)+.22*smoothstep(6.1,8.,s)
		"lodging":
			yaw=-.82*smoothstep(1.2,2.95,s)-2.3*smoothstep(5.6,6.99,s)+2.33*smoothstep(7.3,8.75,s)
		"bed":
			yaw=-.21*smoothstep(1.4,3.4,s)-.72*smoothstep(6.2,8.65,s)+4.0*smoothstep(9.2,10.85,s)
			pitch-=.24*smoothstep(3.1,5.,s)+.41*smoothstep(6.,8.1,s)-.69*smoothstep(9.2,10.65,s)
		"echo":
			yaw=-.35*smoothstep(2.,4.,s)+3.5*smoothstep(5.48,7.09,s)-.46*smoothstep(7.7,9.7,s)
			pitch-=.27*smoothstep(5.,7.,s)
		"feast":
			yaw=.18*smoothstep(.65,1.7,s)-.27*smoothstep(2.,3.65,s)-.83*smoothstep(6.,9.1,s)
			pitch-=.31*smoothstep(7.1,9.,s)
	p.orbit_yaw=h.global_rotation.y+PI+yaw+.017*sin(s*1.8)
	p.orbit_pitch=pitch+.009*sin(s*2.4)
	p.update_camera()
