extends SceneTree
const TREE = preload("res://addons/procedural_trees/tree_generator.gd")

func _initialize() -> void:
	var builder := TREE.new()
	for kind in TREE.Species.values():
		var a := builder.build(kind,460,212).surface_get_arrays(0)
		var copy := builder.build(kind,460,212).surface_get_arrays(0)
		var autumn := builder.build(kind,460,173).surface_get_arrays(0)
		var other := builder.build(kind,461,212).surface_get_arrays(0)
		if a[Mesh.ARRAY_VERTEX] != copy[Mesh.ARRAY_VERTEX] or a[Mesh.ARRAY_COLOR] != copy[Mesh.ARRAY_COLOR]:
			fail("Seed reproduction failed")
			return
		if a[Mesh.ARRAY_VERTEX] != autumn[Mesh.ARRAY_VERTEX] or a[Mesh.ARRAY_COLOR] == autumn[Mesh.ARRAY_COLOR]:
			fail("Changing colour must only change vertex colours")
			return
		if a[Mesh.ARRAY_VERTEX] == other[Mesh.ARRAY_VERTEX]:
			fail("No variation in geometry")
			return
		print(TREE.Species.keys()[kind], " triangles ", a[Mesh.ARRAY_VERTEX].size()/3)
	var pine := builder.build(TREE.Species.PINE,460,212,true).surface_get_arrays(0)
	var recoloured := builder.build(TREE.Species.PINE,460,173,true).surface_get_arrays(0)
	if pine[Mesh.ARRAY_VERTEX] != recoloured[Mesh.ARRAY_VERTEX] or pine[Mesh.ARRAY_COLOR] == recoloured[Mesh.ARRAY_COLOR]:
		fail("Distant pine colour changed geometry or had no effect")
		return
	if pine[Mesh.ARRAY_VERTEX].size()/3 > 150:
		fail("Distant pine exceeds triangle budget")
		return
	print("Ridge pine triangles ",pine[Mesh.ARRAY_VERTEX].size()/3)
	var preview := preload("res://scenes/previews/procedural_tree.tscn").instantiate()
	root.add_child(preview)
	await process_frame
	var original = preview.mesh
	preview.tree_seed += 1
	if not original or original == preview.mesh:
		fail("Preview did not regenerate")
		return
	preview.queue_free()
	print("PASS four species, colour independence, repeatability, editable preview")
	quit()

func fail(message: String) -> void:
	push_error(message)
	quit(1)
