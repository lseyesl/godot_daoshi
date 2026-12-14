extends SceneTree
const FOREST = preload("res://addons/procedural_trees/forest.gd")
const LINE = preload("res://addons/procedural_trees/tree_line.gd")

func _initialize() -> void:
	call_deferred("run")

func positions(node) -> Array[Vector3]:
	var list: Array[Vector3] = []
	var count := 0
	for child in node.get_children(true):
		if child is MultiMeshInstance3D:
			count += child.multimesh.instance_count
			for i in child.multimesh.instance_count:
				list.append(child.multimesh.get_instance_transform(i).origin)
	require(count == node.tree_positions.size(),"instance count")
	# The dummy rendering driver always returns identity transforms.
	if DisplayServer.get_name() == "headless":
		list.assign(node.tree_positions)
	return list

func require(ok: bool, check: String) -> void:
	if not ok:
		push_error(check)
		quit(1)

func run() -> void:
	var forest := FOREST.new()
	var manual := Marker3D.new()
	forest.add_child(manual)
	forest.area_size = Vector2(20,20)
	forest.density = 12
	forest.weights = Vector4(1,0,0,0)
	root.add_child(forest)
	var line := LINE.new()
	root.add_child(line)
	await physics_frame
	await physics_frame
	await process_frame
	var trees := positions(forest)
	require(trees.size()>5 and trees.size()<=48,"density")
	for i in trees.size():
		for j in i:
			require(trees[i].distance_to(trees[j])>=forest.min_spacing,"spacing")
	require(positions(line).size()==8,"both sides")
	forest.colour_seed += 1
	line.side = 1
	line.jitter = 0
	await physics_frame
	await physics_frame
	await process_frame
	require(positions(forest)==trees,"positions changed on recolour")
	require(manual.get_parent()==forest,"removed unrelated node")
	require(positions(line).size()==4,"one side")
	for t in positions(line):
		require(is_equal_approx(t.x,-3.5),"wrong side")
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(80,1,80)
	ground.add_child(shape)
	ground.position.y = 2.5
	root.add_child(ground)
	forest.snap_to_ground = true
	line.curve.clear_points()
	for i in 3:
		await physics_frame
	require(positions(line).is_empty(),"empty path")
	require(positions(forest).size()==trees.size(),"missing ground")
	for t in positions(forest):
		require(absf(t.y-3)<.001,"surface projection")
	ground.rotation.z = deg_to_rad(50)
	await physics_frame
	forest.request_rebuild()
	for i in 3:
		await physics_frame
	require(positions(forest).is_empty(),"slope limit")
	print("PASS forest seeds, spacing, manual children, projection, slopes, path sides and clearing")
	quit()
