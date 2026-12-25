extends SceneTree
const Timber = preload("res://scenes/parts/joinery/timber.gd")
const Front = preload("res://scenes/parts/joinery/frontage.gd")
const Kit = preload("res://scenes/interiors/furniture_kit.gd")
const Lots = preload("res://scenes/interiors/residents.gd").LOTS
var group := Node3D.new()
var target := OS.get_cmdline_user_args()[0]

func add(id, mesh):
	assert(mesh and mesh.get_surface_count())
	var item := MeshInstance3D.new()
	item.name = id
	item.mesh = mesh
	group.add_child(item)
	item.owner = group

func save_pack(id):
	group.name = id
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	assert(doc.append_from_scene(group, state) == OK)
	assert(doc.write_to_filesystem(state, target.path_join(id + ".glb")) == OK)
	print(id, " ", group.get_child_count())
	for node in group.get_children():
		node.free()

func _initialize():
	for path in ["res://scripts/bridge_study/trees/", "res://scripts/world/masters/baked/"]:
		for file in DirAccess.get_files_at(path):
			if file.ends_with(".res"):
				var levels = load(path + file).get_meta("levels")
				for i in levels.size():
					add(("bank_" if path.contains("study") else "town_") + file.get_basename() + "_lod" + str(i), levels[i])
	save_pack("trees")
	for id in ["door","window"]:
		var piece = load("res://scenes/parts/joinery/" + id + ".gd").new()
		for style in piece.Style.size():
			piece.style = style
			for part in ([0,-1,1,2] if id == "door" else [0,1,2,3]):
				add("%s_%s_%d" % [id,piece.Style.keys()[style],part], piece.piece(part))
		piece.free()
	save_pack("joinery")
	for i in 4:
		add("roof_" + str(i), preload("res://scenes/parts/joinery/street_roof.gd").build(6.,6.,1,24,i))
	for i in [3,4,6,8]:
		var front = Front.new(Transform3D.IDENTITY,6.,i,1,i==8,false)
		front.architecture()
		if front.kind != Front.Type.HOME:
			var part = front.kit.finish()
			if part: add("front_" + str(i), part)
	save_pack("streets")
	for i in 12:
		var m = Timber.new()
		var kit = Kit.new(m, "meal", i%3)
		if i<6: kit.support(Vector3.ZERO,1.15,.72,.78,Kit.TABLES[i])
		elif i<9: kit.stool(Vector3.ZERO,.46,.42)
		else: kit.oil(Vector3.ZERO)
		add(["table","stand","seat","lamp"][i/3]+"_"+str(i), m.finish())
	save_pack("furniture")
	for lot in Lots:
		var kind = Lots[lot][0]
		var m = Timber.new()
		var worn = Front.new(Transform3D.IDENTITY,6.,lot,1,false,false)
		worn.kit = m
		preload("res://scenes/interiors/keepsakes.gd").new().furnish(m,{"lot":lot},worn,kind,0.,Vector3.ZERO,Kit.new(m,kind,lot%3))
		add("lot_%02d_%s" % [lot,kind],m.finish())
	save_pack("keepsakes")
	group.free()
	quit()
