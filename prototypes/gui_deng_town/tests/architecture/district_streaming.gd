extends SceneTree
## Exercise in-flight reversal, cold entry, warm walking and release in the live
## town. Run again with -- --xr-sim to include shared viewport throttling.
var failures:=0
var xr:bool
var budget
var stream
var peak:=0
var switches:=0
var nearest:=INF

func _initialize():call_deferred("run")

func check(ok:bool,label:String):
	if not ok:
		failures+=1
		push_error(label)

func frame(eye:Vector3):
	await process_frame
	# Multiple physics ticks before a draw may consume only one frame budget.
	for i in 4:budget.update(eye)
	check(stream.pending.size()<=(1 if xr else 2),"Request budget")
	var loaded:=0
	for part in budget.roofs:
		check(part.visible and part.mesh!=null,"No geometry for "+part.name)
		if part.has_meta("full_path") and part.has_meta("full_tiles"):loaded+=1
	peak=maxi(peak,loaded)

func settle(eye:Vector3):
	for i in 600:
		await frame(eye)
		if not stream.busy():return
		# Fixed-fps headless tests can run faster than worker I/O.
		OS.delay_msec(1)
	check(false,"Street loading never settled")

func check_handover():
	var before:=root.mesh_lod_threshold
	var culling:=root.use_occlusion_culling
	var visibility=preload("res://scripts/runtime/town_visibility.gd").new()
	visibility.vr=true
	for rollback in [false,true]:
		var first:=Node.new()
		var next:=Node.new()
		root.add_child(first)
		root.add_child(next)
		visibility.hold_viewport(first,root)
		root.set_meta(visibility.VR_SLOT,1234)
		visibility.hold_viewport(next,root)
		(first if not rollback else next).free()
		check(root.get_meta(visibility.VR_SLOT,-1)==1234,"Lost pending actor slot")
		check(root.mesh_lod_threshold>=2.,"Shared XR budget dropped during handover")
		if DisplayServer.get_name()!="headless":check(root.use_occlusion_culling,"Shared culling dropped")
		(next if not rollback else first).free()
		check(not root.has_meta(visibility.VR_SLOT),"Leaked actor slot")
		check(root.mesh_lod_threshold==before and root.use_occlusion_culling==culling and not root.has_meta(visibility.USERS),"Restore viewport settings")

func run():
	check_handover()
	var town=load("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	town.set_physics_process(false)
	town.player.set_physics_process(false)
	budget=town.visual_budget
	stream=budget.stream
	xr="--xr-sim" in OS.get_cmdline_user_args()
	check(budget.vr==xr,"XR mode")
	if not stream:
		check(false,"Expected a baked street cache")
	else:
		await walk()
	town.queue_free()
	await process_frame
	if stream:check(not stream.busy(),"Outstanding street requests on exit")
	OS.delay_msec(400)
	print("District stream XR=",xr," peak=",peak," swaps=",switches," closest=",nearest," failures=",failures)
	quit(int(failures>0))

func walk():
	var remote=Vector3.UP*200.
	var start=Vector3(-10.55,2.72,-46.72)
	await settle(remote)
	if xr:
		var slot=stream.VR_SLOT
		var previous=root.get_meta(slot)
		root.set_meta(slot,Engine.get_process_frames()+12)
		budget.update(start)
		check(stream.pending.is_empty() and not stream.waiting.is_empty(),"Do not overlap actor uploads")
		root.set_meta(slot,previous)
	await frame(start)
	check(not stream.pending.is_empty(),"Expected cold requests")
	# Warp away before results are collected. Completion must inspect the
	# new demand even if the camera then stops completely.
	await settle(remote)
	for part in budget.roofs:
		if part.has_meta("full_path"):
			check(not part.has_meta("full_tiles") and part.mesh==part.get_meta("distant_tiles"),"Stale delivery")
	await settle(start)
	var count=budget.roofs.filter(func(p):return p.has_meta("full_path")).size()
	check(peak>0 and peak<count,"Bounded initial district")
	print("Entry peak ",peak," of ",count," street details")
	var previous=budget.roofs.map(func(part):return part.mesh)
	# 0.10 m per frame at 60 Hz is faster than normal walking.
	for i in 1201:
		var eye=start+Vector3.BACK*(600.-absf(i-600))*.1
		await frame(eye)
		for j in budget.roofs.size():
			var part=budget.roofs[j]
			var box=part.global_transform*part.custom_aabb
			var distance=eye.distance_to(eye.clamp(box.position,box.end))
			if previous[j]!=part.mesh:
				nearest=minf(nearest,distance)
				switches+=1
				previous[j]=part.mesh
			if distance<(16. if xr else 18.4):
				check(part.has_meta("full_tiles") and part.mesh==part.get_meta("full_tiles"),"Lost close detail "+part.name)
	check(switches>0 and nearest>=(16. if xr else 18.4),"Unexpected close swap")
	previous.clear()
	await settle(remote)
	for cell in budget._cells:
		if cell.path.is_empty():continue
		check(not cell.failed and cell.full==null and not cell.part.has_meta("full_tiles"),"Release "+cell.path)
	await frame(start)
	check(not stream.pending.is_empty(),"Expected pending work at shutdown")
