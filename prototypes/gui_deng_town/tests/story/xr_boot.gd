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
		assert(t.visual_budget.vr and t.tree_lod.middle_range==24.)
		assert(t.get_node("Town/Terraces").roof_triangles<180000)
		assert(t.visual_budget.roofs.any(func(roof):return roof.mesh==roof.get_meta("distant_tiles")))
		assert(not p.model.visible and not root.use_xr)
		assert(not p.model.is_physics_processing() and not p.face.is_processing())
		assert(p.model.skin.get_node("Detail").pending.is_empty())
		var drape=p.model.skeleton.get_node("ShenDrape")
		assert(not drape.active and drape.samples==0)
		assert(not ResourceLoader.has_cached("res://assets/shen-zhao.glb"))
		assert(root.has_meta("xr_actor_upload"))
		var at=p.camera.global_position
		p.xr.snap(.5)
		assert(p.camera.global_position.distance_to(at)<.001)
		p.xr.snap(-.5)
		assert(t.field_guide.get_viewport() is SubViewport)
		assert(p.xr.left_hand.wrist.visible and p.xr.left_hand.wrist.state==Vector2i(3,0))
		p.xr.apply_buttons({"answer_echo":true})
		assert(Input.is_action_pressed("answer_echo"))
		p.xr.apply_buttons({"guide":true})
		assert(paused and t.field_guide.opened and not Input.is_action_pressed("answer_echo"))
		p.xr.apply_buttons({"guide":true})
		assert(paused)
		p.xr.apply_buttons({})
		p.xr.apply_buttons({"guide":true})
		assert(not paused and not t.field_guide.opened)
		p.xr.apply_buttons({})
		p.xr.apply_buttons({"guide":true})
		p.xr.apply_buttons({})
		var book=p.xr.book
		assert(paused and book.pointer.enabled and book.close.visible)
		var locked=book.screen.global_transform
		var original=p.xr.head.transform
		p.xr.head.rotate_y(.45)
		assert(book.screen.global_transform.is_equal_approx(locked))
		var hand=p.xr.hands[1]
		var old_hand=hand.transform
		p.xr.apply_buttons({"grab":true})
		hand.position.x+=.21
		p.xr.apply_buttons({"grab":true})
		var released=book.screen.global_transform
		assert(absf(locked.origin.distance_to(released.origin)-.21)<.001)
		p.xr.apply_buttons({})
		hand.transform=old_hand
		p.xr.apply_buttons({})
		assert(book.screen.global_transform.is_equal_approx(released))
		p.xr.head.transform=original
		book.set_open(false)
		book.set_open(true)
		assert(book.screen.global_transform.is_equal_approx(locked))
		var aim=p.xr.head.to_global(Vector3(0,-.442,-1.65))
		p.xr.hands[1].look_at(aim)
		for j in 8:await process_frame
		assert(book.pointer.get_node("RayCast").is_colliding())
		p.xr.mock_trackers[1].set_input("trigger_click",true)
		for j in 4:await process_frame
		p.xr.mock_trackers[1].set_input("trigger_click",false)
		for j in 4:await process_frame
		assert(not paused and not book.pointer.enabled and not book.pointer.visible and not book.close.visible)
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
		for j in 4:await physics_frame
		assert(p.xr.right_hand.held.is_picked_up() and p.xr.right_hand.pickup.picked_up_object==p.xr.right_hand.held)
		p.xr.apply_buttons({})
		assert(not p.xr.right_hand.held)
		assert(not p.xr.right_hand.pickup.picked_up_object)
		for i in 150:await physics_frame
		assert(not drape.active and drape.samples==0)
	else:
		assert(not p.xr and p.first_person and p.camera.current and not root.use_xr)
	t.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("PASS XR start ",OS.get_cmdline_user_args())
	quit()
