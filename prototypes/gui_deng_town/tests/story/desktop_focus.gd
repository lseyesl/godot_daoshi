extends SceneTree
func _initialize():call_deferred("run")
func run():
	var t=preload("res://scenes/main.tscn").instantiate()
	root.add_child(t)
	for i in 6:await physics_frame
	t.set_physics_process(false)
	var p=t.player
	p.set_first_person(true)
	p.reset_at(Vector3(-2.96,.01,-8.47))
	p.orbit_pitch=-.39
	p.orbit_yaw=2.7
	p.update_camera()
	assert(t.choose_target()=="ledger")
	var edge=p.camera.to_global(Vector3.FORWARD.rotated(Vector3.UP,.7))
	assert(not p.looking_at_item(edge,false) and p.looking_at_item(edge,true))
	p.orbit_yaw+=PI
	p.update_camera()
	assert(not t.request_interaction("ledger"))
	p.set_first_person(false)
	assert(t.choose_target()=="ledger")
	p.set_first_person(true)
	var room=t.survival.room
	t.clock.hour=21.
	t.set_apparitions_night(true)
	p.reset_at(Vector3(-.15,.03,-21.))
	assert(room.source(t,"ghost")=="")
	p.reset_at(Vector3(2.44,.03,-22.57))
	assert(room.source(t,"ghost")=="keeper")
	room.offered=true
	assert(room.reserved(t))
	t.exploration.advance(t,.15)
	assert(t.exploration.active_ghost==null)
	room.update(t,1.)
	assert(t.innkeeper.accent.light_energy<t.innkeeper.accent_energy*.3)
	p.set_first_person(false)
	room.update(t,.2)
	assert(not room.reserved(t))
	assert(t.innkeeper.figure.transform.is_equal_approx(t.innkeeper.initial_transform))
	assert(is_equal_approx(t.innkeeper.accent.light_energy,t.innkeeper.accent_energy))
	p.set_first_person(true)
	room.answered(t,"keeper")
	room.answered(t,"pane")
	room.update(t,.1)
	p.reset_at(Vector3(-4.52,.01,-10.))
	p.orbit_pitch=-.15
	p.orbit_yaw=PI
	p.update_camera()
	assert(not t.request_interaction("fourth/enter"))
	p.orbit_yaw=.26
	p.update_camera()
	assert(t.request_interaction("fourth/enter"))
	assert(t.choose_target()!="fourth/leave")
	assert(room.threshold.joinery.visible)
	p.set_first_person(false)
	room.update(t,.02)
	assert(not room.threshold.joinery.visible and t.choose_target()=="fourth/leave")
	p.set_first_person(true)
	room.update(t,.02)
	assert(room.threshold.joinery.visible)
	p.reset_at(room.guest.to_global(Vector3(0,.04,3.65)))
	p.orbit_yaw=PI
	p.update_camera()
	assert(t.request_interaction("fourth/leave") and room.stage(t)==2)
	p.orbit_yaw=.26
	p.update_camera()
	assert(t.request_interaction("fourth/enter"))
	p.reset_at(room.guest.to_global(Vector3(.54,.04,-1.48)))
	p.orbit_yaw=PI
	p.update_camera()
	assert(not t.request_interaction("fourth/book") and not t.request_interaction("fourth/leave"))
	p.orbit_yaw=0.
	p.orbit_pitch=-.42
	p.update_camera()
	assert(t.request_interaction("fourth/book") and not t.request_interaction("fourth/leave"))
	assert(room.knock_wait>1.2 and not room.outside.playing)
	room.update_door(t,1.)
	assert(room.vibration==0. and room.knock_wait>0.)
	for i in 20:room.update_door(t,.017)
	assert(room.vibration>0. and room.outside.position.z>4.15)
	var hud=t.field_guide
	Input.action_press("interact")
	hud.toggle_book()
	hud.rescue(3.)
	assert(room.inside)
	Input.action_release("interact")
	hud.rescue(.02)
	Input.action_press("interact")
	hud.rescue(1.)
	assert(room.inside)
	hud.rescue(1.1)
	Input.action_release("interact")
	assert(not paused and not room.inside and room.knock_wait<0. and room.vibration==0.)
	t.queue_free()
	await process_frame
	OS.delay_msec(350)
	print("PASS gaze, keeper reservation, view switch, unread return, book, knock and rescue")
	quit()
