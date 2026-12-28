extends "../architecture/stage_visibility.gd"
## Fixed daylight / midnight reference cameras. All four trees are photographed
## within the running town, with the same building LOD and a held wind phase.
const Sites=preload("res://scripts/world/masters/studies/placements.gd")
const VIEWS={
	"pine":[Vector3(-10.6,4.3,68),Vector3(-5.4,4.77,62.6)],
	"pass":[Vector3(-9.6,5.55,75),Vector3(-9,7.45,67)],
	"gate":[Vector3(2.3,1.64,25.8),Vector3(-2.8,3.3,20.5)],
	"south":[Vector3(-10.55,2.72,-46.72),Vector3(-10.55,1.73,-37.5)],
	"willow":[Vector3(8.5,2.1,-22.6),Vector3(1,3.54,-31)],
	"ginkgo":[Vector3(-10.55,2.72,-46.72),Vector3(-6.225,3.45,-38.58)],
	"pagoda":[Vector3(-3.25,2.1,14.5),Vector3(-3.75,4.3,7.45)],
}

func run():
	var args=OS.get_cmdline_user_args()
	var tree_study=not Sites.legacy
	var label="study" if tree_study else "original"
	var previous=Engine.time_scale
	var scene=await prepare_scene(args)
	var lod=scene.tree_lod
	lod.set_process(false)
	var p=scene.player
	var rows={}
	var bench=args.has("bench")
	var pairs={}
	var heroes=lod.grove._trees.filter(Sites.is_landmark)
	if heroes.size()!=4:
		push_error("Unexpected number of study trees")
		quit(1)
		return
	for key in VIEWS:
		if args.has("single") and not args.has(key):continue
		var eye=VIEWS[key][0]
		p.position=eye-Vector3.UP*1.6
		for i in 110:p.update_camera()
		p.camera.global_position=eye
		p.camera.look_at(VIEWS[key][1])
		lod.update_view(eye)
		while lod.task>=0:
			OS.delay_usec(500)
			lod.update_view(eye)
		scene.dwellings.advance(scene)
		for hour in ([14.] if args.has("day") else [14.,0.]):
			var tag=key+("_day" if hour else "_night")
			scene.clock.hour=hour
			scene.set_apparitions_night(scene.clock.is_night())
			scene.update_hillside_lighting()
			scene.visual_budget.update(eye)
			for m in lod.grove._wind.values():m.set_shader_parameter("wind_clock",2.)
			for i in 2:await draw()
			var prefix=args[0].path_join(label+"-"+tag)
			rows[tag]=record(p.camera,"" if bench else prefix)
			if args.has("pairs") and tree_study and hour==14. and key in ["pine","pagoda","willow","ginkgo"]:
				var kind={"pine":0,"pagoda":1,"willow":2,"ginkgo":3}[key]
				var hero=heroes.filter(func(t):return t.get_meta("master_kind")==kind)[0]
				pairs[key]=await measure_pairs(lod,hero,p.camera,prefix)
			if bench:
				var times=[]
				for i in 5:
					var start=Time.get_ticks_usec()
					await draw()
					# Read back a completed frame, including the wait for the GPU.
					root.get_texture().get_image()
					times.append(Time.get_ticks_usec()-start)
				rows[tag].append(times)
				print(tag," usec ",times)
	FileAccess.open(args[0].path_join(label+".json"),FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	if not pairs.is_empty():
		FileAccess.open(args[0].path_join("pairs.json"),FileAccess.WRITE).store_string(JSON.stringify(pairs,"  "))
	Engine.time_scale=previous
	scene.queue_free()
	await process_frame
	quit()

# Hold the town camera still. Only the target tree changes. This isolates
# transition costs from the simultaneous change of buildings and neighbours.
func measure_pairs(lod,hero,camera,prefix):
	var samples=[]
	var levels=lod.grove.levels_for(hero)
	var initial=hero.get_meta("level")
	var fade=hero.get_node("TreeHandoff")
	lod.grove._show_level(hero,levels[0],0)
	for i in 7:
		if i%2==1:
			var target=(i+1)/2
			lod.set_process(true)
			lod.grove._show_level(hero,levels[target],target)
			lod.set_process(false)
			fade.set_process(false)
			fade.advance(fade.DURATION*.5)
		elif i>0:
			fade.advance(fade.DURATION)
		await draw()
		samples.append(record(camera,prefix+"-step"+str(i)).slice(1))
	lod.grove._show_level(hero,levels[initial],initial)
	return samples
