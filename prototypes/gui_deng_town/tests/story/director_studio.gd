extends SceneTree
var failures=0
func check(ok,why):
	if not ok:
		push_error(why)
		failures+=1
func _initialize():run.call_deferred()
func run():
	var s=load("res://scenes/systems/director.tscn").instantiate()
	root.add_child(s)
	for j in 5:await physics_frame
	var t=s.stage
	check(t.save_game("user://forbidden-director-check.dat")==ERR_UNAUTHORIZED and not t.load_game("user://forbidden-director-check.dat"),"save isolation")
	for mode in 4:
		s.camera_mode(mode)
		await physics_frame
		check(s.lens.current and s.lens.global_transform.is_finite(),"camera")
	s.set_control("hour",21.)
	s.set_control("rain",.61)
	s.set_control("fog",.032)
	s.set_control("light",.8)
	s.set_control("sound",-9.)
	s.direct("掌柜",Vector3(1.,0.,24.),15.,true,"idle")
	for j in 4:await physics_frame
	check(t.innkeeper.figure.visible and t.innkeeper.global_position.distance_to(Vector3(1.,0.,24.))<.01,"ghost")
	check(absf(t.sky.effective_rain-.61)<.01 and absf(t.clock.hour-21.)<.01,"environment")
	s.release_actor("掌柜")
	var group=t.wildlife.habitats[0]
	s.direct(str(group.name),group.global_position,0.,true,"watch")
	check(group.reaction=="watch","wildlife")
	s.release_actor(str(group.name))
	for idx in [1,2,3,4,5,6,7,8,0]:
		s.select_beat(idx)
		for j in 3:await physics_frame
		s.cue_beat()
		if idx==1:check(s.stage.found.has("ledger"),"ledger")
		if idx==3:check(s.stage.umbrella.held(),"take")
		if idx==4:check(s.stage.clock.is_night(),"dusk")
		if idx==2:check(s.stage.encounter.active,"inn")
		if idx==5:check(s.stage.umbrella.held(),"umbrella")
		if idx in [6,7,8]:check(s.stage.stage=={6:1,7:2,8:4}[idx],"red phase "+str(idx))
		if idx==7:check(is_instance_valid(s.stage.echo),"red")
		if idx==0:check(s.stage.cycle==0 and s.stage.found.is_empty(),"reset")
	s.toggle_record()
	Input.action_press("move_forward")
	for j in 32:await physics_frame
	Input.action_release("move_forward")
	s.toggle_record()
	check(s.take.size()>28 and s.take[0].bones.size()>10 and s.take[0].root.origin.distance_to(s.take.back().root.origin)>.25,"motion")
	s.scrub(0.)
	s.camera_mode(1)
	s.scrub(s.duration())
	check(s.subject.global_position.is_equal_approx(s.take.back().root.origin) and not s.figure.visible,"replay")
	s.resume_live()
	if not s.vacant_slot():
		quit(1)
		return
	s.set_control("hour",19.)
	var cues=s.performance
	cues.key(0.,{})
	cues.key(.25,s.gesture_bank["回望"])
	cues.show_at(.2,"掌柜",false)
	cues.show_at(.4,"掌柜",true)
	cues.sound(.125,"石板脚步",-6.,-.4)
	s.refresh_keys()
	check(s.save_plan(),"save")
	s.take.clear()
	check(s.load_plan() and s.take.size()>28 and s.overrides.hour==19.,"load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.plan_path()))
	check(cues.poses.size()==2 and cues.sounds.size()==1 and cues.visibility.size()==2,"cue round trip")
	s.scrub(.25)
	var head=s.rig.find_bone("Head")
	var turned=s.rig.get_bone_pose(head)
	check(not s.actors["掌柜"].visible and not turned.is_equal_approx(s.take[15].bones[head]),"performance")
	s.scrub(.5)
	check(s.actors["掌柜"].visible,"visibility")
	s.scrub(.25)
	check(s.rig.get_bone_pose(head).is_equal_approx(turned) and cues.voices.is_empty(),"silent deterministic seek")
	cues.fire(0.,.125)
	cues.fire(.125,.25)
	check(cues.voices.size()==1,"event boundary")
	s.resume_live()
	var previous=[]
	for source in OS.get_cmdline_user_args():
		check(DirAccess.copy_absolute(source,ProjectSettings.globalize_path(s.plan_path()))==OK,"copy take")
		check(s.load_plan() and s.take.size()==241 and s.keys.size()==2,"open take")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(s.plan_path()))
		if previous:check(previous==s.take,"identical motion track")
		previous=s.take.duplicate(true)
		s.scrub(2.)
		check(s.rig.get_bone_pose(5).is_equal_approx(s.take[120].bones[5]),"midpoint bones")
		check(not s.stage.is_physics_processing(),"story paused")
		s.resume_live()
		check(s.stage.is_physics_processing(),"story resumed")
	s.queue_free()
	await process_frame
	OS.delay_msec(400)
	print("Director failures ",failures)
	quit(int(failures>0))
