extends SceneTree
func _initialize():call_deferred("run")
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var scene=preload("res://addons/local_fog/demo/local_fog.tscn").instantiate()
	root.add_child(scene)
	var folder=OS.get_cmdline_user_args()[0]
	var frames={}
	for key in ["off","still","flow","replay","lite","inside"]:
		for bank in [scene.get_node("Low"),scene.get_node("Upper")]:
			bank.frozen=true
			bank.enabled=key!="off"
			bank.phase=12. if key=="flow" else 0.
			bank.quality=0 if key=="lite" else 1
			bank.refresh()
		if key=="inside":scene.get_node("Camera").position=Vector3(0,1.2,-1)
		for i in 4:await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		frames[key]=hash(img.get_data())
		if img.save_png(folder+"/demo-"+key+".png")!=OK:
			quit(1)
			return
	print(frames)
	quit(int(frames.off==frames.still or frames.flow==frames.still or frames.still!=frames.replay))
