extends SceneTree
## Explicit offline bake. Refuse to overwrite hand-sculpted regions by default.
func _initialize() -> void:
	call_deferred("bake")

func bake() -> void:
	var folder := "res://terrain/regions"
	DirAccess.make_dir_recursive_absolute(folder)
	if not DirAccess.get_files_at(folder).is_empty() and not "--replace" in OS.get_cmdline_user_args():
		push_error("Back up edited terrain and pass -- --replace to regenerate the four regions.")
		quit(1)
		return
	var field := preload("landform.gd").new()
	var camera := Camera3D.new()
	root.add_child(camera)
	var land := Terrain3D.new()
	land.free_editor_textures = false
	land.region_size = 256
	land.collision_mode = 0
	land.clipmap_target = camera
	root.add_child(land)
	var image := Image.create(512,512,false,Image.FORMAT_RF)
	for z in range(-256,256):
		for x in range(-256,256):
			image.set_pixel(x+256,z+256,Color(field.height(x,z),0,0))
	# Relax steep talus on the outer slopes only. Protect the river, town and roads.
	for step in 3:
		var copy := image.duplicate() as Image
		for z in range(-254,254):
			for x in range(-254,254):
				if field.margin(x,z)<4 or absf(x-field.river(z))<7:
					continue
				var cell := Vector2i(x+256,z+256)
				var h := copy.get_pixelv(cell).r
				var delta := 0.
				for off: Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
					var dh := copy.get_pixelv(cell+off).r-h
					delta += signf(dh)*maxf(0,absf(dh)-.83)*.16
				image.set_pixelv(cell,Color(h+delta,0,0))
	land.data.import_images([image,null,null],Vector3(-256,0,-256),0,1)
	land.data.save_directory(folder)
	print("Terrain regions ",land.data.region_locations," range ",land.data.get_height_range())
	quit()
