extends SceneTree
const Detail = preload("res://addons/procedural_trees/detailed_tree.gd")

func _initialize():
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
		print(kind," parts ",counts)
	print("PASS painted trees")
	quit()
