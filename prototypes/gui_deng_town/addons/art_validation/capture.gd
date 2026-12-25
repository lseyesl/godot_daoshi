extends SceneTree
## Standalone adapter. A project can point art_validation/capture_script at its own runner.
const Report := preload("report.gd")
const Geometry := preload("geometry.gd")
const HOURS := {"day":15.,"dusk":17.6,"night":0.,"dawn":6.55}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	if args.size()<4 or DisplayServer.get_name()=="headless":
		quit(1)
		return
	var folder: String = args.pop_front()
	var baseline: String = args.pop_back().trim_prefix("review=")
	var profile := args.has("profile")
	args.erase("profile")
	var full: bool = args.pop_back()=="four-times"
	DirAccess.make_dir_recursive_absolute(folder)
	var scene = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(scene)
	for i in 5:
		await physics_frame
	var checks := Geometry.new()
	if scene.has_method("validation_geometry"):
		scene.validation_geometry(checks)
	else:
		checks.record("覆盖","场景",false,"缺少 validation_geometry，未执行几何检查")
	if not scene.has_method("set_validation_hour"):
		push_error("Expected set_validation_hour(hour) on main scene root")
		quit(1)
		return
	if profile:
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var rows := {}
	for id in args:
		if not id.is_valid_identifier():
			quit(1)
			return
		var camera := scene.find_child(id,true,false) as Camera3D
		if not camera:
			push_error("Camera not found: "+id)
			quit(1)
			return
		camera.make_current()
		for phase in HOURS:
			if not full and phase not in ["day","night"]:
				continue
			scene.set_validation_hour(HOURS[phase])
			for i in (8 if profile else 3):
				await RenderingServer.frame_post_draw
			var key: String = id+"-"+phase
			var image := root.get_texture().get_image()
			if image.save_png(folder.path_join(key+".png"))!=OK:
				quit(1)
				return
			rows[key] = {"camera":str(camera.global_transform),"hour":HOURS[phase],"fov":camera.fov,
				"size":[image.get_width(),image.get_height()],"debug":0,"engine":Engine.get_version_info().string,
				"renderer":RenderingServer.get_current_rendering_method(),"adapter":RenderingServer.get_video_adapter_name(),
				"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}
			if profile:
				var samples := []
				for j in 30:
					await RenderingServer.frame_post_draw
					samples.append([Performance.get_monitor(Performance.TIME_PROCESS)*1000.,
						RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()),
						RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())])
				rows[key].process_renderCPU_GPU_ms = samples
	var ok := Report.write(folder.path_join("views.json"),JSON.stringify(rows,"\t"))
	ok = ok and Report.new().finish(folder,baseline,checks,args.size()*(4 if full else 2))
	scene.queue_free()
	await process_frame
	quit(0 if ok else 1)
