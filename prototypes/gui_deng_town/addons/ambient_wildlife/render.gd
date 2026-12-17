extends SceneTree
func _initialize():run.call_deferred()
func run():
	var out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var d=preload("demo.tscn").instantiate()
	root.add_child(d)
	d.automatic=false
	d.label.hide()
	for i in [0,1,2,3,4,5,6,7,8,9,10,11]:
		d.select(i)
		d.angle=.8
		for j in 12:d.step(1./24.)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(d.animal.species+".png"))
	if "movie" in OS.get_cmdline_user_args():
		var frame=0
		for i in [0,2,5,8,11]:
			d.select(i)
			for j in (150 if i==0 else 76):
				d.step(1./24.)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out.path_join("%04d.png"%frame))
				frame+=1
	d.free()
	await process_frame
	quit()
