extends SceneTree
func _initialize():call_deferred("run")
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var panel=preload("res://addons/resident_catalog/panel.gd").new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for x in [[0,"09",0],[0,"09",1],[1,"戏面",0],[3,"木桶",0],[4,"铜钟",0],[2,"深宅",1],[5,"纸扎铺",0]]:
		panel.group.select(x[0])
		panel.search.text=x[1]
		panel.mode.select(x[2])
		panel.filter_list()
		if x[0]==0:
			panel.search.text=""
			panel.filter_list(9)
		panel.stage.redraw()
		for i in 4:await RenderingServer.frame_post_draw
		var name="%s-%s"%[x[0],x[2]]
		print(name," ",panel.heading.text)
		if root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/"+name+".png")!=OK:quit(1)
	panel.queue_free()
	await process_frame
	await process_frame
	quit()
