extends SceneTree
const VIEWS=preload("res://tools/art_validation/town/capture.gd").VIEWS
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	var folder=args[0]
	var version=args[1]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var scene=load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	for i in 6:await physics_frame
	scene.set_physics_process(false)
	var p=scene.player
	p.playback_enabled=false
	for layer in scene.find_children("*","CanvasLayer",true,false):layer.visible=false
	var sky=scene.sky
	if version!="old":
		sky.frozen=true
		sky.reset_phase()
	var rows={}
	for key in ["gate","bridge","ascent","temple","quay"]:
		var v=VIEWS[key][1]-VIEWS[key][0]
		p.position=VIEWS[key][0]
		p.orbit_yaw=atan2(-v.x,-v.z)
		p.orbit_pitch=asin(v.normalized().y)-.14
		p.model.rotation.y=atan2(v.x,v.z)
		p.velocity=Vector3.ZERO
		for i in 110:p.update_camera()
		for h in ([0.,17.5,12.] if key in ["bridge","quay"] else [0.]):
			scene.clock.hour=h
			scene.set_apparitions_night(scene.clock.is_night())
			for mode in ([version,"hybrid"] if version!="old" and key in ["bridge","quay"] else [version]):
				if mode=="hybrid":load("res://examples/environment/day_night/sky_maps/setup.gd").install(sky)
				elif version!="old":sky.hdri_enabled=false
				scene.update_hillside_lighting()
				for i in 4:await RenderingServer.frame_post_draw
				var id="%s-%s-%s"%[mode,key,h]
				var image=root.get_texture().get_image()
				assert(image.save_png(folder+"/"+id+".png")==OK)
				rows[id]=[str(p.camera.global_transform),sky.atmosphere.tonemap_exposure,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)]
				print(id," ",rows[id])
	FileAccess.open(folder+"/"+version+"-town.json",FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	quit()
