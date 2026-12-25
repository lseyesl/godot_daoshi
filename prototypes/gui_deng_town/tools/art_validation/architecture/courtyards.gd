extends SceneTree
## See tools/art_validation/README.md for resolutions and the optional plan pass.
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	var folder=args[0]
	var version=args[1]
	RenderingServer.render_loop_enabled=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var scene=load("res://scenes/main.tscn").instantiate()
	scene.capture_mouse=false
	root.add_child(scene)
	for i in 6:await physics_frame
	scene.set_physics_process(false)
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
	var rows={}
	p.hide()
	var views={
		"west":[Vector3(-30,4.47,-22),Vector3(-33,4.74,-31)],
		"south":[Vector3(-12,1.66,15.9),Vector3(-19,2.55,16.1)],
		"tea":[Vector3(-5.25,2.6,10.15),Vector3(-9,2.15,15.1)],
		"dye":[Vector3(24,2.1,-26),Vector3(19,2.1,-28)],
		"loom":[Vector3(-2,1.6,-19),Vector3(-10,1.6,-23)],
		"inside":[Vector3(-10,1.6,-24),Vector3(-6,1.6,-22)]
	}
	if "market" in args or "opera" in args:
		views={
			"stage":[Vector3(-8.95,1.62,-35.8),Vector3(-7.6,3.15,-46)],
			"square":[Vector3(-3.6,1.62,-35.25),Vector3(-8.65,2.92,-45)],
			"market":[Vector3(-9,1.62,-36),Vector3(-15,1.98,-43.85)],
			"shop":[Vector3(-11.6,1.7,-40.75),Vector3(-16,2.03,-44)],
			"east":[Vector3(-5.2,1.6,-40),Vector3(-1.15,2.06,-44.6)],
			"lane":[Vector3(-12.8,1.75,-40.72),Vector3(-12.8,1.9,-49)]
		}
	var front_view=views.get("stage")
	if "wings" in args or "opera" in args:
		views={
			"herbs":[Vector3(-18.24,2.58,-48.56),Vector3(-21,3.42,-50.4)],
			"drying":[Vector3(-18.2,1.81,-58.61),Vector3(-21.89,1.,-57.15)],
			"silk":[Vector3(-4.57,1.62,-52.27),Vector3(-1.67,1.28,-50.76)],
			"wings":[Vector3(-12.45,2.72,-48.32),Vector3(-10.6,2.48,-49.35)],
			"audience":[Vector3(-10.55,2.72,-46.72),Vector3(-10.55,1.73,-37.5)]
		}
	if "opera" in args:
		views={"front":front_view,"south":views.audience,"yard":views.drying,
			"trim":[Vector3(-10.52,1.67,-41.52),Vector3(-10.55,3.77,-46.5)]}
		for key in ["front","south","yard"]:views[key+"_night"]=views[key]
	scene.clock.hour=14.
	scene.update_hillside_lighting()
	if "plan" in args:
		await capture_plan(scene,sky,folder+"/"+version+"-plan.png")
		return
	for key in views:
		p.position=views[key][0]-Vector3.UP*1.6
		if "dwellings" in scene:scene.dwellings.advance(scene)
		for i in 110:p.update_camera()
		p.camera.global_position=views[key][0]
		p.camera.look_at(views[key][1])
		if "opera" in args:
			scene.clock.hour=0. if key.ends_with("_night") else 14.
			scene.set_apparitions_night(scene.clock.is_night())
			scene.update_hillside_lighting()
			await process_frame
			RenderingServer.force_draw()
		await process_frame
		RenderingServer.force_draw()
		await process_frame
		RenderingServer.force_draw()
		var frame=root.get_texture().get_image()
		var counts=[str(p.camera.global_transform),sky.atmosphere.tonemap_exposure]
		for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
			counts.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,metric))
		rows[key]=counts
		print(key,counts)
		if frame.save_png(folder+"/"+version+"-"+key+".png")!=OK:
			quit(1)
			return
	FileAccess.open(folder+"/"+version+".json",FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	scene.queue_free()
	await process_frame
	quit()

# Survey only. Never compare this uncapped view to the player render budget.
func capture_plan(scene,sky,path):
	await process_frame
	var c=Camera3D.new()
	scene.add_child(c)
	c.current=true
	c.projection=Camera3D.PROJECTION_ORTHOGONAL
	c.size=96.
	c.attributes=null
	root.use_occlusion_culling=false
	for m in scene.find_children("*","GeometryInstance3D",true,false):
		m.visibility_range_end=0.
		m.visibility_range_begin=0.
		m.lod_bias=128.
	c.global_position=Vector3(-2,45,-14)
	c.rotation.x=-PI/2
	sky.atmosphere.tonemap_exposure=1.8
	sky.atmosphere.fog_enabled=false
	sky.atmosphere.volumetric_fog_enabled=false
	for i in 3:
		await process_frame
		RenderingServer.force_draw()
	quit(0 if root.get_texture().get_image().save_png(path)==OK else 1)
