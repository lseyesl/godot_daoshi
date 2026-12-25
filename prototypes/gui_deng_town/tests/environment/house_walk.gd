extends "res://tests/runtime/story_walk.gd"
## Start on the approach. From here use the live controller, interaction and town clock.
func run():
	town=load("res://scenes/main.tscn").instantiate()
	town.capture_mouse=false
	root.add_child(town)
	for i in 20:await physics_frame
	p=town.player
	var h=town.dwellings.homes[36]
	var a=town.horror_audio
	var e=a.events
	var d=e.director
	town.arrived=true
	town.clock.hour=22.
	town.set_apparitions_night(true)
	p.reset_at(h.to_global(Vector3(h.entry,.36,-1.15)))
	p.orbit_yaw=h.global_rotation.y+PI
	d.started.connect(func(id,room):print("start ",id," ",room))
	d.ended.connect(func(id,ok):print("finished ",id," ",ok))
	var cues=[]
	a.sound.sounded.connect(func(id,at):cues.append(id);print(id," at ",h.to_local(at)))
	for i in 350:await physics_frame
	print("Approach ",h.to_local(p.global_position)," busy ",a.reserved(town)," target ",town.choose_target())
	var recording=AudioEffectRecord.new()
	var bus=AudioServer.get_bus_index(a.sound.bus_name)
	var args=OS.get_cmdline_user_args()
	if "--record" in args:
		AudioServer.add_bus_effect(bus,recording)
		recording.set_recording_active(true)
	await action("home/36/door")
	for i in 26:await physics_frame
	e.night=true
	var pool=e.choices(h,false)
	var sample=RandomNumberGenerator.new()
	for i in 500:
		sample.seed=i
		if sample.randf()<.20 and pool.keys()[sample.randi_range(0,pool.size()-1)]=="intruder":
			d.rng.seed=i
			print("Seed ",i," choices ",pool.keys())
			break
	# Enter on foot and stop past the sweep.
	Input.action_press("move_forward")
	for i in 190:
		await physics_frame
		if h.to_local(p.global_position).z>1.77:break
	Input.action_release("move_forward")
	print("Inside ",h.to_local(p.global_position)," event ",d.active," busy ",a.reserved(town))
	for i in 850:await physics_frame
	if h.opened or not "slam" in cues or not "giggle" in cues or not "shriek" in cues:fail("missing event")
	Input.action_press("move_back")
	for i in 70:
		await physics_frame
		if h.to_local(p.global_position).z<1.38:break
	Input.action_release("move_back")
	await action("home/36/door")
	for i in 22:await physics_frame
	Input.action_press("move_back")
	for i in 110:
		await physics_frame
		if h.to_local(p.global_position).z<-.6:break
	Input.action_release("move_back")
	if not h.opened or town.dwellings.inside!=0:fail("exit")
	if "--record" in args:
		recording.set_recording_active(false)
		if recording.get_recording().save_to_wav(args[-1])!=OK:fail("record")
		AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	print("Leave ",h.to_local(p.global_position)," failed ",failed)
	quit(int(failed))
