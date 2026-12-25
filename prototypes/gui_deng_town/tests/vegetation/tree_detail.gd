extends SceneTree
const Builder = preload("res://addons/procedural_trees/detailed_tree.gd")
const Plant = preload("res://addons/procedural_trees/tree.gd")

func _initialize():
	call_deferred("run")

func run():
	var generator := Builder.new()
	for kind in Builder.Species.values():
		var largest := 0
		for number in range(451,467):
			for far in [false,true]:
				var mesh := generator.build(kind,number,212,far)
				var data := mesh.surface_get_arrays(0)
				var same := generator.build(kind,number,212,far).surface_get_arrays(0)
				var other := generator.build(kind,number,173,far).surface_get_arrays(0)
				if mesh.get_surface_count()!=1 or data[Mesh.ARRAY_VERTEX]!=same[Mesh.ARRAY_VERTEX] or data[Mesh.ARRAY_COLOR]!=same[Mesh.ARRAY_COLOR]:
					return fail("batch or reproducibility")
				if data[Mesh.ARRAY_VERTEX]!=other[Mesh.ARRAY_VERTEX] or data[Mesh.ARRAY_COLOR]==other[Mesh.ARRAY_COLOR]:
					return fail("colour independence")
				for n in data[Mesh.ARRAY_NORMAL]:
					if not n.is_finite() or n.length_squared()<.95: return fail("invalid normal")
				var triangles := mesh.get_faces().size()/3
				if far and kind==Builder.Species.PINE and triangles>150: return fail("ridge budget")
				if not far:
					largest=maxi(largest,triangles)
					if triangles>7000: return fail("near budget")
					generator.reduce_detail=true
					var low := generator.build(kind,number,212)
					generator.reduce_detail=false
					if low.get_faces().size()>=mesh.get_faces().size(): return fail("no LOD reduction")
					if low.get_faces().slice(0,30)!=mesh.get_faces().slice(0,30): return fail("root moved")
		print(Builder.Species.keys()[kind], " sampled max triangles ", largest)
	var node := Plant.new()
	root.add_child(node)
	var original := node.mesh.get_faces()
	node.detailed_style=true
	var updated := node.mesh.get_faces()
	if original==updated: return fail("style switch")
	var scene := PackedScene.new()
	if scene.pack(node)!=OK: return fail("pack")
	node.free()
	var copy = scene.instantiate()
	root.add_child(copy)
	if copy.mesh.get_faces()!=updated: return fail("scene reload")
	copy.detailed_style=false
	if copy.mesh.get_faces()!=original: return fail("classic mesh")
	copy.free()
	print("PASS detailed style, 128 combinations, single surface, deterministic colour, distant budget, scene restore")
	quit()

func fail(message):
	push_error(message)
	quit(1)
