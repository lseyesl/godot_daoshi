extends SceneTree
## Compare the same scripted player at 90 Hz on both revisions (headless CPU).
func _initialize():run.call_deferred()

func check_weights(detail,rig):
	var used={}
	for part in detail.parts:
		if part.name not in ["Wardrobe","Bell"]:continue
		for s in part.mesh.get_surface_count():
			var a=part.mesh.surface_get_arrays(s)
			for k in a[Mesh.ARRAY_WEIGHTS].size():
				if a[Mesh.ARRAY_WEIGHTS][k]>.01:
					used[part.skin.get_bind_name(a[Mesh.ARRAY_BONES][k])]=true
	for side in [".L",".R"]:
		for stem in ["Sleeve","Cuff","HemFront","HemBack","Sash"]:
			assert(rig.find_bone(stem+side)>=0 and used.has(stem+side),stem+side)

func run():
	var args=OS.get_cmdline_user_args()
	var p=load("res://scripts/player.gd").new()
	p.playback_enabled=false
	root.add_child(p)
	p.set_physics_process(false)
	p.model.set_grounding(false)
	var detail=p.model.skin.get_node("Detail")
	var rig=p.model.skeleton
	var drape=rig.get_node_or_null("ShenDrape")
	if not args.has("baseline"):assert(drape and rig.get_bone_count()==103)
	detail.set_process(false)
	for distance in [12.,3.]:
		detail.prefetch(distance)
		while not detail.pending.is_empty():await process_frame
	assert(p.model.play_action("run",0.,1.,true))
	var report=[]
	for tier in 5:
		if tier<4:
			detail.select_level([3.,8.,15.,26.][tier])
			assert(detail.level==tier)
			if drape:check_weights(detail,rig)
		else:p.model.hide()
		for i in 30:await process_frame
		var start=drape.samples if drape else 0
		var first=drape.poses.duplicate() if drape else null
		var times=[]
		var previous=Time.get_ticks_usec()
		for frame in 360:
			await process_frame
			var now=Time.get_ticks_usec()
			times.append(now-previous)
			previous=now
		var updates=drape.samples-start if drape else 0
		if drape:
			if tier==4:assert(not drape.active and updates==0)
			else:
				assert(updates>0 and updates<=360 and drape.active)
				assert(first!=drape.poses)
				if tier>0:assert(updates<report[-1].updates)
		times.sort()
		report.append({"tier":tier,"updates":updates,"p50_us":times[179],"p95_us":times[341],"p99_us":times[356]})
	if drape:
		p.model.show()
		await process_frame
		await process_frame
		assert(drape.active and not drape.fresh)
	print("Drape CPU ",report)
	if args.size():FileAccess.open(args[0],FileAccess.WRITE).store_string(JSON.stringify(report))
	p.free()
	quit()
