extends SceneTree
func _initialize():call_deferred("run")
func run():
	var action_map=load("res://openxr_action_map.tres")
	assert(action_map.get_interaction_profile_count()>=3)
	var t=preload("res://scenes/main.tscn").instantiate()
	root.add_child(t)
	for i in 10:await physics_frame
	var p=t.player
	if "--xr-sim" in OS.get_cmdline_user_args():
		assert(p.xr and p.xr.hands.size()==2 and p.camera==p.xr.head and p.camera.current)
		assert(not p.model.visible and not root.use_xr)
		var at=p.camera.global_position
		p.xr.snap(.5)
		assert(p.camera.global_position.distance_to(at)<.001)
		p.xr.snap(-.5)
	else:
		assert(not p.xr and p.first_person and p.camera.current and not root.use_xr)
	t.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("PASS XR start ",OS.get_cmdline_user_args())
	quit()
