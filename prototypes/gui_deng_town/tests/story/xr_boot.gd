extends SceneTree
func _initialize():call_deferred("run")
func run():
	var action_map=load("res://openxr_action_map.tres")
	var profiles=[]
	for profile in action_map.interaction_profiles:
		var path=profile.interaction_profile_path
		if not path.get_file() in ["touch_controller","pico4_controller","index_controller"]:continue
		profiles.append(path)
		for side in ["left","right"]:
			var actions=[]
			for binding in profile.bindings:
				if binding.binding_path.begins_with("/user/hand/"+side+"/"):actions.append(binding.action.resource_name)
			for key in ["primary","primary_click","aim_pose","ax_button","by_button","trigger","grip","haptic"]:
				assert(key in actions,path+" "+side+" "+key)
	assert(profiles.size()==3)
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
		assert(t.field_guide.get_viewport() is SubViewport)
		assert(p.xr.left_hand.flames[2].visible)
		p.xr.apply_buttons({"answer_echo":true})
		assert(Input.is_action_pressed("answer_echo"))
		p.xr.apply_buttons({"guide":true})
		assert(paused and t.field_guide.opened and not Input.is_action_pressed("answer_echo"))
		p.xr.apply_buttons({"guide":true})
		assert(paused)
		p.xr.apply_buttons({})
		p.xr.apply_buttons({"guide":true})
		assert(not paused and not t.field_guide.opened)
		p.xr.apply_buttons({"burn_ward":true})
		assert(Input.is_action_pressed("burn_ward"))
		p.xr.release_actions()
		assert(not Input.is_action_pressed("burn_ward"))
		p.xr.apply_buttons({})
		var ledger=t.item_nodes.ledger
		p.reset_at(ledger.global_position+Vector3(0,.05,1.1))
		for j in 3:await physics_frame
		assert(t.choose_target()=="ledger")
		p.xr.hands[1].look_at(ledger.global_position+Vector3.UP*.09)
		p.xr.update_hands()
		assert(p.xr.pointed=="ledger")
		p.xr.apply_buttons({"grab":true})
		assert(t.found.has("ledger") and p.xr.right_hand.held.get_child_count()>0)
		p.xr.apply_buttons({})
		assert(not p.xr.right_hand.held)
		for i in 150:await physics_frame
	else:
		assert(not p.xr and p.first_person and p.camera.current and not root.use_xr)
	t.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("PASS XR start ",OS.get_cmdline_user_args())
	quit()
