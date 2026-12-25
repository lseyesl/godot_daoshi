extends SceneTree

const Driver = preload("res://scripts/characters/innkeeper_expressions.gd")

func _initialize():
	var args := OS.get_cmdline_user_args()
	var imported := args.is_empty()
	var directory := "" if imported else args[0]
	var files := PackedStringArray()
	if imported:
		for folder in ["res://assets","res://assets/spirits/innkeeper","res://assets/spirits/faces","res://assets/townsfolk"]:
			for name in DirAccess.get_files_at(folder):
				if name.ends_with(".glb") and (folder!="res://assets" or name=="shen-zhao.glb"):
					files.append(folder.path_join(name))
	else:
		files=DirAccess.get_files_at(directory)
	var count := 0
	for file in files:
		if file.get_extension() != "glb":
			continue
		var model: Node
		if imported:
			model=load(file).instantiate()
		else:
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			assert(doc.append_from_file(directory.path_join(file), state) == OK)
			model=doc.generate_scene(state)
		var node_name := "InnkeeperFace" if file.get_file() == "keeper.glb" else "SpiritFace"
		var mesh := model.find_child(node_name,true,false) as MeshInstance3D
		assert(mesh and mesh.skin and mesh.get_blend_shape_count()==24)
		var rigs := model.find_children("*","Skeleton3D")
		assert(rigs.size()==1)
		var bones:int=rigs[0].get_bone_count()
		assert(bones==92 if not imported else bones>=93)
		if imported:
			for side in ["left","right"]:
				for finger in ["thumb","index","middle","ring","pinky"]:
					for j in range(1,4):
						assert(rigs[0].find_bone("%s_hand_%s_%s"%[side,finger,j])>=0)
		var driver := Driver.new()
		driver.auto_blink = false
		for i in range(24):
			assert(is_zero_approx(mesh.get_blend_shape_value(i)))
		assert(driver.bind(mesh))
		var peaks := PackedFloat32Array()
		peaks.resize(24)
		for surface in mesh.mesh.get_surface_count():
			var shapes := mesh.mesh.surface_get_blend_shape_arrays(surface)
			assert(shapes.size()==24)
			var base: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for i in range(24):
				var points: PackedVector3Array = shapes[i][Mesh.ARRAY_VERTEX]
				assert(points.size()==base.size())
				for j in points.size():
					var delta := points[j]
					if mesh.mesh.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED:
						delta -= base[j]
					assert(delta.is_finite())
					peaks[i] = maxf(peaks[i],delta.length())
		for channel in driver.channels:
			var i: int = driver.channels[channel]
			assert(peaks[i] > .0001 and peaks[i] < .1)
			assert(driver.set_channels({channel:1.0},0.))
			assert(is_equal_approx(mesh.get_blend_shape_value(i),1.))
		for mood in Driver.PRESETS:
			assert(driver.set_expression(mood,1.,0.))
			assert(driver.active==mood)
		driver.reset()
		driver.blink()
		driver.advance(.09)
		for side in ["l","r"]:
			assert(mesh.get_blend_shape_value(driver.channels["eyes_closed_"+side])>.99)
		driver.speech = 1.
		driver.advance(.3)
		assert(mesh.get_blend_shape_value(driver.channels.jaw_drop)>.7)
		assert(mesh.get_blend_shape_value(driver.channels.pucker)>.29)
		driver.reset()
		for i in range(24):
			assert(is_zero_approx(mesh.get_blend_shape_value(i)))
		print(file," channels=24 bones=",bones," presets=7 blink speech reset OK")
		driver.free()
		model.free()
		count += 1
	assert(count==11)
	print("Validated 11 faces and 264 channels")
	quit()
