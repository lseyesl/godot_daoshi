extends RefCounted
const Detail = preload("res://addons/procedural_trees/detailed_tree.gd")
const LOD = preload("res://addons/procedural_trees/tree_lod.gd")

static func build(kind:int, tree_seed:int, pigment:int):
	var builder := Detail.new()
	builder.tag_parts = true
	var mesh := builder.build(kind,tree_seed,pigment)
	mesh.set_meta("tree_recipe",[kind,tree_seed,pigment])
	return mesh

static func install(host:Node) -> LOD:
	var manager := LOD.new()
	manager.name = "TreeLOD"
	manager.profile.edge_density = .68
	host.add_child(manager)
	for node in host.find_children("*","MeshInstance3D",true,false):
		if node.mesh and node.mesh.has_meta("tree_recipe") and node.visible:
			if node.get_surface_override_material(0): continue
			var override = node.material_override
			if override and not (override is ShaderMaterial and override.shader == preload("res://addons/vegetation_wind/wind.gdshader")): continue
			var key:Array = node.mesh.get_meta("tree_recipe")
			var simple := Detail.new()
			simple.reduce_detail = true
			var low := simple.build(key[0],key[1],key[2],true)
			low.surface_set_material(0,node.mesh.surface_get_material(0))
			manager.register(node,key[0],low)
	for node in host.walk.get_children():
		if node is MultiMeshInstance3D and node.multimesh.mesh.has_meta("landmark_tree"):
			if node.material_override or node.multimesh.instance_count != 1: continue
			manager.register(node,Detail.Species.LOCUST)
	return manager
