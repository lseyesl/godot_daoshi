extends SceneTree
func _initialize():call_deferred("run")
func run():
	var t=load("res://examples/materials/material_gallery.tscn").instantiate()
	root.add_child(t)
	for i in 4:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join("gallery.png"))
	t.visible=false
	t.sky.environment=null
	var studio=load("res://addons/material_library/studio.gd").new()
	root.add_child(studio)
	for id in t.library.BUILTINS:
		studio.preview(t.library.presets[id],0,20,false,0)
		for i in 2:await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image().get_region(Rect2i(400,100,800,800))
		image.resize(128,128,Image.INTERPOLATE_LANCZOS)
		image.save_png("res://addons/material_library/thumbnails/"+id+".png")
	quit()
