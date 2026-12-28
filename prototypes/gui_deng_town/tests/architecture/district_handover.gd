extends SceneTree

var failures:=0

func check(valid:bool):
	if not valid:
		failures+=1
		push_error("Viewport handover check failed")

func _initialize():call_deferred("run")

## A replacement town enters the same viewport before the previous one exits.
func run():
	if DisplayServer.get_name()=="headless" or "--xr-sim" not in OS.get_cmdline_user_args():
		push_error("Run with a graphics display and -- --xr-sim")
		quit(1)
		return
	var initial:=root.mesh_lod_threshold
	root.use_occlusion_culling=false
	var a=load("res://scenes/main.tscn").instantiate()
	a.capture_mouse=false
	root.add_child(a)
	for i in 3:await physics_frame
	check(root.use_occlusion_culling)
	check(root.mesh_lod_threshold>=2.)
	var b=load("res://scenes/main.tscn").instantiate()
	b.capture_mouse=false
	root.add_child(b)
	check(root.get_meta(a.visual_budget.USERS).towns==2)
	root.remove_child(a)
	a.queue_free()
	for i in 3:await physics_frame
	check(root.use_occlusion_culling)
	check(root.mesh_lod_threshold>=2.)
	check(root.has_meta("xr_actor_upload"))
	check(root.get_camera_3d()==b.player.xr.head)
	print("Handover culling ",root.use_occlusion_culling," threshold ",root.mesh_lod_threshold," XR users ",root.get_meta(b.visual_budget.USERS).xr)
	b.queue_free()
	for i in 3:await process_frame
	check(not root.has_meta("xr_actor_upload"))
	check(not root.use_occlusion_culling)
	check(is_equal_approx(root.mesh_lod_threshold,initial))
	print("Two worlds, restored threshold ",root.mesh_lod_threshold," failures ",failures)
	OS.delay_msec(500)
	quit(1 if failures else 0)
