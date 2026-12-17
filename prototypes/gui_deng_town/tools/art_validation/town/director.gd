extends SceneTree
var s
var out
func _initialize():run.call_deferred()
func shot(pos,target):
	return Transform3D(Basis.IDENTITY,pos).looking_at(target)
func run():
	var args=OS.get_cmdline_user_args()
	out=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	s=load("res://scenes/systems/director.tscn").instantiate()
	root.add_child(s)
	for j in 4:await physics_frame
	var p=s.subject
	s.set_control("hour",17.65)
	s.set_control("fog",.024)
	s.set_control("rain",0.)
	s.show_hud(false)
	p.reset_at(Vector3(2.,.05,29.))
	p.orbit_yaw=0.
	p.model.rotation.y=PI
	s.direct("掌柜",Vector3(3.1,.04,31.1),180.,true,"idle")
	s.camera_mode(3)
	s.toggle_record()
	Input.action_press("move_forward")
	for i in 241:
		p._physics_process(1./60.)
		p.animation.advance(1./60.)
		s.capture_pose(1./60.)
	Input.action_release("move_forward")
	s.toggle_record()
	var end=p.global_position
	print("END ",end," ",s.take[0].root," bones ",s.take[0].bones.size())
	s.scrub(0.)
	s.stage.process_mode=Node.PROCESS_MODE_DISABLED
	s.sections.current_tab=4
	s.fps_picker.value=20
	for i in 2:
		s.keys.clear()
		if i==0:
			s.add_key(0.,shot(Vector3(1.02,2.22,31.75),Vector3(2.2,1.52,24.)),58.)
			s.add_key(4.,shot(end+Vector3(-.76,1.47,2.8),end+Vector3(.45,1.58,-4.)),51.)
		else:
			s.add_key(0.,shot(Vector3(2.62,1.54,26.85),Vector3(2.36,1.34,29.)),40.)
			s.add_key(4.,shot(end+Vector3(.92,1.42,-2.06),end+Vector3(.04,1.32,.48)),36.)
		s.scrub(0.)
		if i==0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out+"/panel.png")
		s.controls.hide()
		if args.size()>1:
			for j in [0,2,4]:
				s.scrub(j)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out+"/cam%d-%d.png"%[i,j])
		else:
			if not s.vacant_slot():
				quit(1)
				return
			if not s.save_plan():
				quit(1)
				return
			DirAccess.copy_absolute(ProjectSettings.globalize_path(s.plan_path()),out+"/slot-%03d.take"%(i+1))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(s.plan_path()))
			if not await s.export_take(20):
				quit(1)
				return
			DirAccess.copy_absolute(s.last_dir+"/shot.mp4",out+"/cam%d.mp4"%i)
	s.queue_free()
	await process_frame
	quit()
