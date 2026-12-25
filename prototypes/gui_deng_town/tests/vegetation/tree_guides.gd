extends SceneTree
func _initialize(): call_deferred("run")

func run():
	var tree = preload("res://addons/procedural_trees/tree.gd").new()
	tree.detailed_style = true
	root.add_child(tree)
	var path := Curve3D.new()
	path.add_point(Vector3.ZERO)
	path.add_point(Vector3(1,2,0))
	path.add_point(Vector3(-1,4,.5))
	var arm := Curve3D.new()
	arm.add_point(Vector3.ZERO)
	arm.add_point(Vector3(-2,.3,.5))
	arm.add_point(Vector3(-3,1.,.65))
	for i in 4:
		tree.species = i
		tree.guide_mix = 0.
		var before = tree.mesh.get_faces()
		tree.trunk_guide = path
		tree.branch_guide = arm
		assert(before==tree.mesh.get_faces())
		tree.guide_mix = 1.
		var after = tree.mesh.get_faces()
		assert(before!=after and before[0]==after[0])
		arm.set_point_position(2,Vector3(-3,1.8,i))
		assert(tree.mesh.get_faces()!=after)
		for vertex in tree.mesh.get_faces(): assert(vertex.is_finite())
		tree.trunk_guide = null
		tree.branch_guide = null
		assert(tree.mesh.get_faces()==before)
	tree.free()
	print("PASS 4 guided trunks, live branch editing, fixed root, restore")
	quit()
