extends SceneTree
const Detail = preload("res://addons/procedural_trees/detailed_tree.gd")

func _initialize():
	call_deferred("run")

func run():
	check_switch()
	check_edges()
	for kind in 4:
		var builder := Detail.new()
		var original := builder.build(kind,460,212)
		builder.tag_parts = true
		var tagged := builder.build(kind,460,212)
		var a := tagged.surface_get_arrays(0)
		assert(original.get_faces() == tagged.get_faces())
		assert(original.surface_get_arrays(0)[Mesh.ARRAY_COLOR] == a[Mesh.ARRAY_COLOR])
		var counts := [0,0,0]
		for uv in a[Mesh.ARRAY_TEX_UV2]:
			counts[int(uv.x)] += 1
		assert(counts[0]>0 and counts[1]>0 and (counts[2]==0)==(kind==1))
		var field = preload("res://addons/procedural_trees/canopy_field.gd")
		var result = field.bake(tagged)
		assert(result.get_faces()==original.get_faces())
		var sky = result.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		assert(sky==field.bake(tagged).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2])
		var darkest := 1.
		var brightest := 0.
		for v in sky:
			assert(v.y>0 and v.y<=1)
			darkest = minf(darkest,v.y)
			brightest = maxf(brightest,v.y)
		assert(darkest==1. if kind==1 else brightest-darkest>.2)
		print("sky ",darkest," .. ",brightest)
		print(kind," parts ",counts)
	print("PASS painted trees")
	quit()

func check_switch():
	var tree = preload("res://addons/procedural_trees/tree.gd").new()
	tree.detailed_style = true
	root.add_child(tree)
	var vertices = tree.mesh.get_faces()
	tree.paint = preload("res://addons/procedural_trees/paint_profile.gd").new()
	tree.paint.bands = 4
	tree.paint.moss_amount = .25
	assert(tree.mesh.surface_get_material(0).get_shader_parameter("moss_amount")==.25)
	assert(tree.mesh.surface_get_material(0).get_shader_parameter("bands")==4)
	assert(tree.mesh.get_faces()==vertices)
	tree.paint.edge_density = 1.
	var layered = tree.mesh.get_faces()
	assert(tree.mesh.get_surface_count()==2)
	var scene := PackedScene.new()
	assert(scene.pack(tree)==OK)
	assert(ResourceSaver.save(scene,"user://painted_tree.tscn")==OK)
	var restored = load("user://painted_tree.tscn").instantiate()
	root.add_child(restored)
	assert(restored.paint.bands==4 and restored.mesh.get_faces()==layered)
	restored.free()
	tree.distant = true
	assert(tree.mesh.surface_get_material(0) is StandardMaterial3D)
	tree.distant = false
	tree.paint = null
	assert(tree.mesh.get_faces()==vertices and tree.mesh.surface_get_material(0) is StandardMaterial3D)
	tree.free()

func check_edges():
	var profile = preload("res://addons/procedural_trees/paint_profile.gd").new()
	var builder := Detail.new()
	builder.tag_parts = true
	for kind in 4:
		var raw := builder.build(kind,460,212)
		profile.edge_density = 0.
		var before = profile.finish(raw,kind)
		profile.edge_density = 1.
		var after = profile.finish(raw,kind)
		assert(before.get_surface_count()==1)
		var original = before.surface_get_arrays(0)
		assert(original==after.surface_get_arrays(0))
		if kind not in [0,2]:
			assert(after.get_surface_count()==1)
			continue
		assert(after.get_surface_count()==2)
		var detail = after.surface_get_arrays(1)
		assert(detail==profile.finish(raw,kind).surface_get_arrays(1))
		var pins:PackedFloat32Array = detail[Mesh.ARRAY_CUSTOM0]
		profile.wind(after,1.2,3.)
		for part in 2:
			assert(after.surface_get_material(part).get_shader_parameter("wind_clock")==3.)
		var positions = detail[Mesh.ARRAY_VERTEX]
		assert(positions.size()>0 and positions.size()<=3000)
		assert(detail[Mesh.ARRAY_INDEX].size()*2==positions.size()*3)
		var anchors := {}
		for vertex in positions: assert(vertex.y>=.039)
		for i in original[Mesh.ARRAY_VERTEX].size():
			if original[Mesh.ARRAY_TEX_UV2][i].x>1.5:
				anchors[original[Mesh.ARRAY_VERTEX][i].snapped(Vector3.ONE*.001)] = true
		for i in range(0,positions.size(),4):
			var root_point = positions[i].lerp(positions[i+3],.105).lerp(positions[i+1].lerp(positions[i+2],.105),.5)
			assert(Vector3(pins[4*i],pins[4*i+1],pins[4*i+2]).distance_to(root_point)<.0001)
			assert(is_equal_approx(pins[4*i+3],-.105))
			assert(anchors.has(root_point.snapped(Vector3.ONE*.001)))
			var uv = detail[Mesh.ARRAY_TEX_UV][i]
			assert(absf(uv.y*3.-kind)<.001)
			assert(positions[i].distance_to(positions[i+1])>.001)
		profile.edge_density = .4
		var sparse = profile.finish(raw,kind).surface_get_arrays(1)
		assert(sparse[Mesh.ARRAY_VERTEX].size()<positions.size())
		print(kind," edge cards ",positions.size()/4)
