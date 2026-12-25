extends SceneTree
const FIELD=preload("res://terrain/terraces.gd")
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	var folder=args[0]
	var version=args[1]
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
		"teashop":[Vector3(2.18,1.78,20),Vector3(-3,2.55,11)],
		"entry":[Vector3(.75,2.12,15.92),Vector3(-5.7,2.35,10.85)],
		"return":[Vector3(-5.25,2.6,10.15),Vector3(1.6,2.1,17)],
		"east":[Vector3(28,2.16,-42),Vector3(31,2.5,-29)],
		"ferry":[Vector3(25.7,2.16,-28.1),Vector3(30.5,2.55,-36.4)],
		"mill":[Vector3(23,2.16,-6.65),Vector3(30,2.46,-4.5)],
		"dye":[Vector3(20.8,2.16,-13.9),Vector3(27,2.3,-20)],
		"west":[Vector3(-34.6,4.85,-30),Vector3(-34.5,4.7,-17)],
		"south":[Vector3(-34.65,4.85,1),Vector3(-34.45,4.6,-13)],
		"north":[Vector3(-33.5,4.8,-40.1),Vector3(-18,3.1,-40.7)],
		"market":[Vector3(-10,1.7,-40.55),Vector3(-23,3.1,-40.65)],
		"bridge":[Vector3(11,2.7,-22.3),Vector3(14,.25,-21.6)],
		"gate":[Vector3(2.2,1.55,22),Vector3(1,1,16)],
		"side":[Vector3(3.8,3.,-13.2),Vector3(1.4,2.1,-16.3)],
		"quay":[Vector3(5.9,1.7,15.),Vector3(1.4,.48,17.)],
		"bend":[Vector3(-13,FIELD.street(-13,3)+1.5,3),Vector3(-22,FIELD.street(-22,6)+1.,6)],
		"roof":[Vector3(6,10,12),Vector3(1,5,7)],
		"land":[Vector3(-7,1.1,7),Vector3(-10,0,5)],
	}
	var plots=scene.get_node("Town/Terraces").plots
	for k in [0,1,2,12]:
		var poly=plots[k]
		var f=(poly[0]+poly[1])*.5
		var c=(poly[0]+poly[2])*.5
		var n=(f-c).normalized()
		var eye=f+n*4.45+n.orthogonal()*1.6
		var y=FIELD.street(c.x,c.y)
		views["lot%d"%k]=[Vector3(eye.x,y+1.76,eye.y),Vector3(f.x,y+2.35,f.y)]
		if k in [0,1,2,12]:
			var low=f+n*2.46-n.orthogonal()*.7
			views["sill%d"%k]=[Vector3(low.x,y+.93,low.y),Vector3(f.x,y+.53,f.y)]
	if "north_market" in args:views["stage"]=[Vector3(-8.95,1.62,-35.8),Vector3(-7.6,3.15,-46)]
	for key in views:
		if "north_market" in args and key not in ["north","market","stage"]:continue
		p.position=views[key][0]-Vector3.UP*1.6
		if "dwellings" in scene:scene.dwellings.advance(scene)
		for i in 110:p.update_camera()
		p.camera.global_position=views[key][0]
		p.camera.look_at(views[key][1])
		for h in ([14.,0.] if key in ["lot0","lot1","lot2","gate","teashop","bend","bridge","stage"] else [14.]):
			scene.clock.hour=h
			scene.set_apparitions_night(scene.clock.is_night())
			scene.update_hillside_lighting()
			for i in 3:await RenderingServer.frame_post_draw
			var id="%s-%s-%s"%[version,key,h]
			var image=root.get_texture().get_image()
			if image.save_png(folder+"/"+id+".png")!=OK:
				quit(1)
				return
			rows[id]=[str(p.camera.global_transform),sky.atmosphere.tonemap_exposure,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)]
			print(id)
	FileAccess.open(folder+"/"+version+"-town.json",FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	scene.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit()
