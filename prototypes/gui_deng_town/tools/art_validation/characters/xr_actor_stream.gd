extends SceneTree
## Headless simulated XR: boot the real town, then stress the streaming path
## with six pre-mounted residents entering close range in one frame.
func _initialize():run.call_deferred()

func run():
	var args=OS.get_cmdline_user_args()
	assert("--xr-sim" in args and DisplayServer.get_name()=="headless")
	var start=Time.get_ticks_usec()
	var town=load("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 10:await physics_frame
	var p=town.player
	assert(p.xr and p.xr.simulated and not p.model.visible)
	var stats={"boot_us":Time.get_ticks_usec()-start,"boot_peak":OS.get_static_memory_peak_usage(),
		"master":ResourceLoader.has_cached("res://assets/shen-zhao.glb")}
	print("Boot ",stats)
	var residents=load("res://scripts/characters/resident.gd")
	var actors=[]
	for id in residents.IDS:
		var actor=residents.new()
		actor.hide()
		root.add_child(actor)
		assert(actor.setup(id,null,true))
		actor.visual.set_grounding(false)
		actor.perform("Stride")
		actors.append(actor)
	for i in 30:await process_frame
	var camera=p.camera
	for i in actors.size():
		var actor=actors[i]
		actor.global_position=camera.to_global(Vector3((i-2.5)*.85,-1.5,-3.1))
		actor.show()
	var frames=[]
	var peak=0
	var ready=-1
	var t0=Time.get_ticks_usec()
	var start_bytes=OS.get_static_memory_usage()
	var high=start_bytes
	var before=t0
	for i in 270:
		await process_frame
		var now=Time.get_ticks_usec()
		var elapsed=now-before
		frames.append(elapsed)
		high=maxi(high,OS.get_static_memory_usage())
		var inflight=0
		var done=true
		for actor in actors:
			var d=actor.model.get_node("Detail")
			inflight+=d.pending.size()
			done=done and d.level==0
		peak=maxi(peak,inflight)
		if ready<0 and done:ready=now-t0
		# Leave disk workers the wall time of a 90 Hz frame. Sleep is not
		# included in measured CPU loop intervals. No GPU or compositor.
		if elapsed<11111:OS.delay_usec(11111-elapsed)
		before=Time.get_ticks_usec()
	assert(ready>=0)
	if root.has_meta("xr_actor_upload"):
		assert(peak<=1 and not stats.master and p.model.skin.get_node("Detail").near.is_empty())
	stats.merge({"peak_requests":peak,"near_ready_us":ready,"extra_bytes":high-start_bytes,
		"peak_bytes":OS.get_static_memory_peak_usage(),"over_11ms":frames.filter(func(n):return n>11111).size()})
	frames.sort()
	for q in [50,95,99,100]:stats[str(q)]=frames[ceili(q*frames.size()/100.)-1]
	print("XR stress ",stats)
	stats["sorted_us"]=frames
	var file=FileAccess.open(args[0],FileAccess.WRITE)
	file.store_string(JSON.stringify(stats))
	file.close()
	for actor in actors:actor.free()
	town.queue_free()
	for i in 4:await process_frame
	quit()
