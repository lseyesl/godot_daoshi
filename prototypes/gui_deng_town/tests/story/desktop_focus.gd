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
	t.queue_free()
	await process_frame
	OS.delay_msec(350)
	print("PASS first person cone, retention, reverse rejection and shoulder fallback")
	quit()
