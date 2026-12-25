extends SceneTree
## Main-scene fixture. Never change story progress. Select each eligible track by RNG seed.
var t
var e
var d
var h
var a
var failures:=0
var heard=[]
var complete=[]
var folder:=""
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:
		push_error(label)
		failures+=1

func move(p):
	t.player.global_position=h.to_global(p)
	t.dwellings.advance(t)

func tick(n):
	for i in n:a.advance(t,1./60.)

func photo(id,eye,target):
	if folder=="":return
	var cam=t.player.camera
	cam.global_position=h.to_global(eye)
	cam.look_at(h.to_global(target))
	for i in 2:
		await process_frame
		RenderingServer.force_draw()
	root.get_texture().get_image().save_png(folder.path_join(id+".png"))

func visit(id):
	t.state.run.erase("house_events")
	a.reset(t)
	h=t.dwellings.homes[13 if id=="feast" else 36]
	h.set_open(id!="feast",true)
	var entry=Vector3(h.entry,.21,0)
	move(entry+Vector3.FORWARD*1.1)
	h.content.illuminate(true)
	e.night=true
	var pool=e.choices(h,id=="feast")
	if not pool.has(id):
		print("missing ",id," lot ",h.lot," eligible ",pool.keys())
		return false
	d.night_chance=1.
	var sample=RandomNumberGenerator.new()
	for i in 200:
		sample.seed=i
		sample.randf()
		if pool.keys()[sample.randi_range(0,pool.size()-1)]==id:
			d.rng.seed=i
			break
	a.previous=t.player.global_position
	e.previous=0
	heard.clear()
	complete.clear()
	tick(2)
	if id!="feast":
		move(entry+Vector3.BACK*.16)
		tick(2)
	print("offer ",id," -> ",d.active," reserved ",a.reserved(t)," inside ",t.dwellings.inside)
	return d.active==id

func run():
	var args=OS.get_cmdline_user_args()
	if "--photos" in args:
		folder=args[-1]
		DirAccess.make_dir_recursive_absolute(folder)
	t=load("res://scenes/main.tscn").instantiate()
	t.capture_mouse=false
	root.add_child(t)
	for i in 20:await physics_frame
	t.set_physics_process(false)
	t.player.set_physics_process(false)
	t.player.set_process(false)
	t.player.hide()
	t.arrived=true
	t.clock.hour=22.
	t.set_apparitions_night(true)
	t.refresh_clock(0.)
	t.update_hillside_lighting()
	t.dwellings.resources[t.dwellings.ROOM]=load(t.dwellings.ROOM)
	a=t.horror_audio
	e=a.events
	d=e.director
	a.sound.sounded.connect(func(key,_at):heard.append(key))
	d.ended.connect(func(_key,ok):complete.append(ok))
	if "--xr-sim" in args:check(t.player.xr and t.player.camera==t.player.xr.head,"VR camera")
	print("XR ",t.player.xr!=null)
	for id in ["intruder","window","bed","echo","lodging","feast"]:
		if not visit(id):
			check(false,"not triggered "+id)
			continue
		var entry=Vector3(h.entry,.21,0)
		var eye=entry+Vector3(0,1.37,2.6)
		var aim=entry+Vector3.UP*1.1
		var pose=t.player.camera.transform
		if id=="feast":
			tick(50)
			check(t.dwellings.use(t,"home/13/door"),"push door")
			tick(2)
			check(e.setting!=null and not a.sound.voice.playing,"bowl and silence")
			move(entry+Vector3.BACK*.16)
			tick(10)
		if id=="intruder":
			tick(42)
			check(h.opened,"no closing on threshold")
			await photo("open",eye,aim)
		for i in 19:
			move(entry+Vector3.BACK*(.16+.1*i))
			if id=="echo" and i==6:t.player.foot_contact.emit("left")
			tick(1)
		tick(36)
		if id=="intruder":
			check(not h.opened and "slam" in heard,"slam")
			for i in 20:await physics_frame
			check(not h.blocker.disabled and h.fraction==0.,"physical closure")
			await photo("closed",eye,aim)
		if id=="window":
			for i in 38:await physics_frame
			check(is_instance_valid(e.shadow) and h.sash.rotation.x>.8,"window")
			var at=h.sash.position-Vector3.UP*.87
			print("window ",at," shadow ",e.shadow.position if e.shadow else null)
			await photo("window",at+Vector3(2.2,-.12,.2),at)
		if id=="bed":
			tick(125)
			var from=h.to_local(t.player.global_position)
			var dest=h.to_local(e.bed)
			for i in 50:
				move(from.lerp(dest,.017*i))
				tick(1)
		if id=="lodging":
			check(not h.content.flame.visible and not h.content.lamp.visible,"blackout")
		tick(850)
		print(id," cues ",heard," completion ",complete)
		check(complete==[true] and h.content.flame.visible and e.setting==null and e.shadow==null,"cleanup "+id)
		if not folder:check(t.player.camera.transform.is_equal_approx(pose),"no camera manipulation")
		if id=="echo":check(heard.count("bare")==2,"two extra footsteps")
		if id=="window":check("shriek" in heard,"scream")
		if id=="bed":check(heard.count("giggle")==2,"laughter")
		if id=="intruder":check("giggle" in heard and "shriek" in heard and "above" in heard,"intruder sequence")
	for mode in ["player","story","episode","exit"]:
		if not visit("intruder"):
			check(false,"interrupt fixture")
			continue
		move(Vector3(h.entry,.21,1.48))
		tick(45)
		check(not h.opened,"closed before "+mode)
		match mode:
			"player":
				move(Vector3(h.entry,.21,1.29))
				check(t.dwellings.use(t,"home/36/door"),"player can reopen")
			"story":t.exploration.focus="bridge"
			"episode":t.episodes.active_lot=36
			"exit":move(Vector3(h.entry,.21,-.4))
		tick(2)
		check(h.opened and not d.active and not a.sound.voice.playing,"cancel "+mode)
		t.exploration.focus=""
		t.episodes.active_lot=0
	if t.player.xr and visit("intruder"):
		move(Vector3(h.entry,.21,.84))
		tick(2)
		move(Vector3(h.entry,.21,1.67))
		var hand=t.player.xr.hands[1]
		var pose=hand.transform
		hand.global_position=h.to_global(Vector3(h.entry,1.,.18))
		tick(55)
		check(d.active=="intruder" and h.opened and not "slam" in heard,"wait for tracked hand")
		hand.transform=pose
		tick(3)
		check(not h.opened,"hand clear")
		d.stop()
	if visit("lodging"):
		tick(55)
		var path="user://house-events-%s.save"%OS.get_process_id()
		check(t.save_game(path)==OK,"mid-event save")
		check(t.load_game(path),"read save")
		check(d.active=="" and d.visited.has(36) and not e.dark,"no replay after load")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		t.inner.return_to_gate(t)
		check(d.visited.is_empty(),"new cycle")
	print("House event failures ",failures)
	t.queue_free()
	await process_frame
	quit(int(failures>0))
