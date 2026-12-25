extends SceneTree
## Capture the real third-person camera. Keep the clock, mist and lantern phase fixed.
const VIEWS=preload("res://tools/art_validation/town/capture.gd").VIEWS
func _initialize(): run.call_deferred()

func run():
	var args=OS.get_cmdline_user_args()
	var folder=args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var scene=load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	for i in 6: await physics_frame
	scene.set_physics_process(false)
	var p=scene.player
	p.playback_enabled=false
	for layer in scene.find_children("*","CanvasLayer",true,false): layer.visible=false
	scene.sky.frozen=true
	scene.sky.reset_phase()
	scene.ambience_driver.elapsed=4.2
	for bank in scene.ambience_driver.banks:
		bank.frozen=true
		bank.phase=4.2
	var rows={}
	for key in ["gate","market","inn","bridge","bamboo","temple"]:
		var v=VIEWS[key][1]-VIEWS[key][0]
		p.position=VIEWS[key][0]
		p.orbit_yaw=atan2(-v.x,-v.z)
		p.orbit_pitch=asin(v.normalized().y)-.14
		p.model.rotation.y=atan2(v.x,v.z)
		p.velocity=Vector3.ZERO
		for i in 110: p.update_camera()
		for period in ["day","night"]:
			scene.clock.hour=12. if period=="day" else 0.
			scene.set_apparitions_night(scene.clock.is_night())
			scene.update_hillside_lighting()
			for i in 2: await RenderingServer.frame_post_draw
			var id=key+"-"+period
			if root.get_texture().get_image().save_png(folder.path_join(id+".png"))!=OK:
				quit(1)
				return
			rows[id]=[str(p.camera.global_transform),p.camera.fov,scene.clock.hour,scene.sky.effective_rain,scene.sky.atmosphere.tonemap_exposure,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
			print(id," ",rows[id])
	FileAccess.open(folder.path_join("views.json"),FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	quit()
