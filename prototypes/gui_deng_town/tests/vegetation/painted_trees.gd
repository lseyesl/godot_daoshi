extends SceneTree
const Detail = preload("res://addons/procedural_trees/detailed_tree.gd")

func _initialize():
	call_deferred("run")

func run():
	check_switch()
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
	var scene := PackedScene.new()
	assert(scene.pack(tree)==OK)
	assert(ResourceSaver.save(scene,"user://painted_tree.tscn")==OK)
	var restored = load("user://painted_tree.tscn").instantiate()
	root.add_child(restored)
	assert(restored.paint.bands==4 and restored.mesh.get_faces()==vertices)
	restored.free()
	tree.distant = true
	assert(tree.mesh.surface_get_material(0) is StandardMaterial3D)
	tree.distant = false
	tree.paint = null
	assert(tree.mesh.get_faces()==vertices and tree.mesh.surface_get_material(0) is StandardMaterial3D)
	tree.free()
