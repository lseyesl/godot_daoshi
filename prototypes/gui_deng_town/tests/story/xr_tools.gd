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
	for j in 6:await process_frame
	assert(lab.prop.is_picked_up())
	var at=lab.prop.global_position
	rig.hands[1].position.x+=.24
	for j in 10:await physics_frame
	assert(lab.prop.global_position.distance_to(at)>.12)
	rig.mock_trackers[1].set_input("grip",0.)
	for j in 60:await physics_frame
	assert(not lab.prop.is_picked_up() and lab.prop.global_position.y<.2)
	rig.pose_mock_hands()
	var move=lab.motion
	assert(move.get_child_count()==0 and not move.is_physics_processing())
	rig.mock_trackers[0].set_input("primary",Vector2(0,1))
	assert(move.walk(.016).y<-.9)
	rig.mock_trackers[1].set_input("primary",Vector2.RIGHT)
	move.steer(.016,Vector2.RIGHT,true)
	move.steer(.016,Vector2.RIGHT,true)
	assert(is_equal_approx(rig.rotation.y,-PI/6.))
	rig.snap(PI/6.)
	rig.mock_trackers[1].set_input("primary",Vector2.ZERO)
	move.steer(.016,Vector2.DOWN,true)
	assert(move.aiming and move.landing.is_finite())
	assert(move.steer(.016,Vector2.RIGHT,true)==Vector3.INF)
	move.steer(.016,Vector2.DOWN,true)
	assert(move.steer(.016,Vector2.ZERO,true).is_finite())
	var tracker=rig.mock_trackers[0].name
	lab.queue_free()
	await process_frame
	await process_frame
	assert(not XRServer.get_tracker(tracker))
	print("PASS XR Tools lab")
	quit()
