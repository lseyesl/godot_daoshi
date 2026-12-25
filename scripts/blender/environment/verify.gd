extends SceneTree
## Verify through the Godot GLB reader. Repack only an isolated copy of each recipe.
var base := OS.get_cmdline_user_args()[0]
var report := {}
var parts := {}
var total := 0
var collisions := 0

func inventory(path):
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	assert(doc.append_from_file(path, state) == OK)
	var root_node := doc.generate_scene(state)
	var entries := {}
	for n in root_node.find_children("*","MeshInstance3D",true,false):
		assert(n.mesh and n.mesh.get_surface_count() and n.get_aabb().size.is_finite())
		entries[str(n.name)] = [n.mesh,n.transform]
	root_node.free()
	return entries

func compare(pack):
	var src = inventory(base.path_join("input/"+pack))
	var dst = inventory(base.path_join("models/"+pack))
	assert(src.size()==dst.size())
	var ids := {}
	for id in src:
		assert(dst.has(id),id)
		var a:Mesh = src[id][0]
		var b:Mesh = dst[id][0]
		var delta = max((a.get_aabb().position-b.get_aabb().position).length(),(a.get_aabb().end-b.get_aabb().end).length())
		assert(delta<.001, "%s bounds %f" % [id,delta])
		assert(src[id][1].is_equal_approx(dst[id][1]),id+" transform")
		if id.begins_with("Collision_"):
			var orig := a.get_faces()
			var rebuilt := b.get_faces()
			assert(orig.size()==rebuilt.size())
			orig.sort()
			rebuilt.sort()
			for i in orig.size():
				assert(orig[i].distance_to(rebuilt[i])<.0001,id)
			collisions+=1
		if pack in ["town-kit.glb","east-bank-kit.glb","ruined-temple-kit.glb"]:
			parts[id]=b
		ids[id]=delta
	total+=src.size()
	report[pack]=ids
	print(pack," checked ",ids.size())

func recipes(path):
	for dir in DirAccess.get_directories_at(path):
		recipes(path.path_join(dir))
	for file in DirAccess.get_files_at(path):
		if not file.ends_with(".tscn") or file in ["door.tscn","window.tscn"]:continue
		var id := file.get_basename()
		var source = path.path_join(file)
		var root_node = load(source).instantiate()
		assert(parts.has(id),id)
		var visual = root_node.get_node("Visual")
		assert(visual and visual.mesh,id)
		var a: AABB = visual.mesh.get_aabb()
		var b: AABB = parts[id].get_aabb()
		assert((a.position-b.position).length()<.002 and (a.end-b.end).length()<.002,id+" recipe bounds")
		visual.mesh=parts[id]
		var result := PackedScene.new()
		assert(result.pack(root_node)==OK)
		var dest := base.path_join("recipes").path_join(source.trim_prefix("res://"))
		DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
		assert(ResourceSaver.save(result,dest,ResourceSaver.FLAG_COMPRESS)==OK)
		var reopened = ResourceLoader.load(dest,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
		assert(reopened.get_child_count()==root_node.get_child_count())
		assert(reopened.get_node("Visual").mesh)
		reopened.free()
		root_node.free()
		parts.erase(id)

func _initialize():
	for file in DirAccess.get_files_at(base.path_join("input")):
		if file.ends_with(".glb"):compare(file)
	print("Mesh instances ",total," collision ",collisions," modules ",parts.size())
	assert(collisions==4 and parts.size()==125)
	recipes("res://scenes/parts")
	recipes("res://scenes/temple_parts")
	assert(parts.is_empty())
	var out := FileAccess.open(base.path_join("models/validation.json"),FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"  "))
	out.close()
	print("PASS")
	quit()
