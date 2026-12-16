extends SceneTree
const VIEWS=preload("res://tools/art_validation/town/capture.gd").VIEWS
func _initialize():call_deferred("run")
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var folder=OS.get_cmdline_user_args()[0]
	var scene=load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	for i in 6:await physics_frame
	scene.process_mode=Node.PROCESS_MODE_DISABLED
	var driver=scene.ambience_driver
	var p=scene.player
	for layer in scene.find_children("*","CanvasLayer",true,false):layer.visible=false
	scene.clock.hour=0.
	scene.set_apparitions_night(true)
	for key in ["inn","bamboo","court"]:
		var v=VIEWS[key][1]-VIEWS[key][0]
		p.position=VIEWS[key][0]
		p.orbit_yaw=atan2(-v.x,-v.z)
		p.orbit_pitch=asin(v.normalized().y)-.14
		p.model.rotation.y=atan2(v.x,v.z)
		for i in 110:p.update_camera()
		for state in ["dry","after-rain","restored"]:
			scene.sky.rain=1. if state=="after-rain" else 0.
			scene.update_hillside_lighting()
			driver.advance(48.,scene.sky.effective_rain)
			driver.elapsed=0.
			scene.sky.rain=0.
			scene.update_hillside_lighting()
			for i in 3:await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(folder+"/"+key+"-"+state+".png")!=OK:
				quit(1)
				return
			print(key," ",state," moisture ",driver.water)
	quit()
