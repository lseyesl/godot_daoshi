extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var lod := preload("res://addons/procedural_trees/tree_lod.gd").new()
	root.add_child(lod)
	lod.profile.edge_density = .8
	var tree := MeshInstance3D.new()
	root.add_child(tree)
	var b := preload("res://addons/procedural_trees/detailed_tree.gd").new()
	var low := b.build(0,460,212,true)
	b.tag_parts = true
	var raw := b.build(0,460,212)
	tree.mesh = raw
	lod.register(tree,0,low)
	lod.update_view(Vector3.ZERO)
	while lod.task>=0:
		await process_frame
		lod.update_view(Vector3.ZERO)
	var high = tree.mesh
	assert(high.get_surface_count()==2)
	lod.strength(.48)
	assert(is_equal_approx(high.surface_get_material(1).get_shader_parameter("wind_strength"),.48))
	for d in [16.,18.,15.5,39.,37.,34.,12.]:
		lod.update_view(Vector3.RIGHT*d)
		print(d," ",lod.entries[0].level," ",tree.mesh.get_faces().size()/3)
		if d in [16.,12.]: assert(tree.mesh==high)
		elif d in [39.,37.]: assert(tree.mesh==low)
		else: assert(tree.mesh.get_surface_count()==1 and tree.mesh!=low)
	assert(lod.builds==1)
	lod.free()
	assert(tree.mesh==raw)
	tree.free()
	print("PASS LOD hysteresis, reuse, wind, release")
	quit()
