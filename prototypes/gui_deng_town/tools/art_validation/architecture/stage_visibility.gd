extends SceneTree
## Compare fixed cameras, walk samples and cumulative group costs. Run the
## no-occlusion control in a fresh process for identical sky and animation timing.
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	var folder=args[0]
	var version=args[1]
	var previous_scale=Engine.time_scale
	var scene=await prepare_scene(args)
	var p=scene.player
	var rows={}
	var south=Vector3(-10.55,2.72,-46.72)
	var direction=Vector3(0,-.99,9.22)
	scene.clock.hour=14.
	scene.update_hillside_lighting()
	var views={"south":south,"south_night":south}
	if "walk" in args:
		views.clear()
		# Camera sweep down the west steps, across the square and past the corner.
		var points=[south,Vector3(-12.69,2.72,-44.35),Vector3(-12.69,1.77,-42.25),
			Vector3(-12.69,1.77,-40.57),Vector3(-9,1.66,-40.75),Vector3(-9,1.65,-36)]
		for j in range(1,points.size()):
			var n=ceili(points[j-1].distance_to(points[j])/.48)
			for i in n:views["step%02d"%views.size()]=points[j-1].lerp(points[j],float(i)/n)
		views["step%02d"%views.size()]=points.back()
	for key in views:
		var eye:Vector3=views[key]
		p.position=eye-Vector3.UP*1.6
		scene.dwellings.advance(scene)
		for i in 110:p.update_camera()
		p.camera.global_position=eye
		p.camera.look_at(eye+direction)
		scene.clock.hour=0. if key.ends_with("night") else 14.
		scene.set_apparitions_night(scene.clock.is_night())
		scene.update_hillside_lighting()
		if "stream" in args and ("walk" not in args or rows.is_empty()):
			await settle_street(scene,eye)
		var prefix=folder+"/"+version+"-"+key
		for i in (1 if "walk" in args else 3):await draw()
		rows[key]=record(p.camera,prefix)
		if "profile" in args:break
	if "profile" in args:
		# Cumulative deltas. Keep the wall occluder and light sources registered
		# while peeling off geometry, so every group sees the same depth test.
		var streets=scene.get_node("Town/Terraces")
		for key in ["Roof_*","Joinery_*","Dwelling*","Town/Terraces","Town/Architecture",
				"Town/LanternWalk","Valley/Slopes","StaticVisualBatches","Valley","Town/TempleHillside"]:
			var parents=streets.find_children(key,"Node3D",false,false) if key.ends_with("*") else [scene.get_node(key)]
			for item in parents:
				if item is GeometryInstance3D or key=="Valley":item.hide()
				else:
					for visual in item.find_children("*","GeometryInstance3D",true,false):visual.hide()
			await draw()
			await draw()
			rows[key]=record(p.camera,"")
	FileAccess.open(folder+"/"+version+".json",FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	Engine.time_scale=previous_scale
	scene.queue_free()
	await process_frame
	quit()

func prepare_scene(args):
	RenderingServer.render_loop_enabled=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var scene=load("res://scenes/main.tscn").instantiate()
	scene.capture_mouse=false
	root.add_child(scene)
	for i in 6:await physics_frame
	scene.set_physics_process(false)
	if scene.visual_budget.has_method("pin_details") and "stream" not in args:
		if not scene.visual_budget.pin_details():push_error("Incomplete fixed-camera street detail")
	var p=scene.player
	p.playback_enabled=false
	for layer in scene.find_children("*","CanvasLayer",true,false):layer.visible=false
	var sky=scene.sky
	sky.frozen=true
	sky.reset_phase()
	if "ambience_driver" in scene:
		scene.ambience_driver.elapsed=0.
		for bank in scene.ambience_driver.banks:
			bank.frozen=true
			bank.reset_phase()
	if "unoccluded" in args:root.use_occlusion_culling=false
	# The renderer builds the static occlusion scene over multiple frames.
	# Warm up with a short frustum, then restore the exact gameplay lens.
	var far=p.camera.far
	p.camera.far=.25
	for i in 16:await draw()
	p.camera.far=far
	# Simulation normally writes the orbit back into the head each physics
	# tick. Freeze tracking before posing the reference camera, and avoid
	# zero-delta velocity samples in XR Tools during the still capture.
	if p.xr:
		assert(p.xr.simulated and p.camera==p.xr.head)
		p.xr.process_mode=Node.PROCESS_MODE_DISABLED
	Engine.time_scale=0.
	p.hide()
	return scene

# Settle the initial teleport with the production budget. The following
# walking samples still execute one normal streaming tick per step.
func settle_street(scene,eye:Vector3):
	var budget=scene.visual_budget
	if not budget.stream:
		push_error("Street catalog not loaded")
		return
	for i in 900:
		if not budget.stream.busy():break
		await process_frame
		OS.delay_msec(1)
		budget.update(eye)
	if budget.stream.busy():push_error("Street prefetch timed out")
	var resident=budget.roofs.filter(func(p):return p.has_meta("full_path") and p.has_meta("full_tiles")).size()
	print("Resident detail ",resident," of ",budget.roofs.size()," cells")

func draw():
	await process_frame
	RenderingServer.force_draw()

func record(cam,prefix):
	var frame=root.get_texture().get_image()
	var stats=[str(cam.global_transform)]
	for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
		stats.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,metric))
	print(prefix," ",stats.slice(1))
	if prefix and frame.save_png(prefix+".png")!=OK:quit(1)
	return stats
