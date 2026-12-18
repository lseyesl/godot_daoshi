extends SceneTree
func _initialize():call_deferred("run")
func run():
	var lab=load("res://addons/xr_system/demo/lab.tscn").instantiate()
	root.add_child(lab)
	var rig=lab.rig
	for i in 4:await physics_frame
	for i in 2:
		assert(rig.gloves[i].is_xr_class("XRToolsHand"))
		assert(rig.hands[i].get_is_active())
		rig.mock_trackers[i].set_input("grip",.8)
		rig.mock_trackers[i].set_input("trigger",.65)
		await physics_frame
		await physics_frame
		var tree=rig.gloves[i].get_node("AnimationTree")
		assert(is_equal_approx(tree.get("parameters/Grip/blend_amount"),.8))
		assert(is_equal_approx(tree.get("parameters/Trigger/blend_amount"),.65))
	var tracker=rig.mock_trackers[0].name
	lab.queue_free()
	await process_frame
	await process_frame
	assert(not XRServer.get_tracker(tracker))
	print("PASS XR Tools lab")
	quit()
