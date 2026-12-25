extends SceneTree
## godot --headless --script scripts/bridge_study/trees/bake.gd
const Library=preload("library.gd")
const Builder=preload("builder.gd")
func _initialize():
	for kind in [0,2]:
		var pack=Resource.new()
		var meshes:Array[ArrayMesh]=[]
		for t in 4:
			var builder=Builder.new()
			builder.tier=t
			builder.tag_parts=true
			builder.reduce_detail=true
			var m=builder.build(kind,1709)
			var mat=ShaderMaterial.new()
			mat.shader=preload("river.gdshader")
			mat.set_shader_parameter("species",kind)
			mat.set_shader_parameter("brush_atlas",Builder.ATLAS)
			mat.set_shader_parameter("ink_sprig",preload("res://addons/procedural_trees/ink_sprig.svg"))
			m.surface_set_material(0,mat)
			m.custom_aabb=m.get_aabb().grow(.45)
			meshes.append(m)
		pack.set_meta("levels",meshes)
		var path=Library.ROOT+("willow.res" if kind==2 else "pine.res")
		if ResourceSaver.save(pack,path,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
		var previous=100000
		for m in Library.levels(kind):
			var count=m.surface_get_array_len(0)/3
			assert(count<previous)
			previous=count
			var a=m.surface_get_arrays(0)
			var low=100.
			for i in a[Mesh.ARRAY_VERTEX].size():
				var p=a[Mesh.ARRAY_VERTEX][i]
				assert(p.is_finite() and a[Mesh.ARRAY_NORMAL][i].is_finite())
				if a[Mesh.ARRAY_TEX_UV2][i].x>=4.:low=minf(p.y,low)
			print(path," ",count," ",m.get_aabb()," leaves min ",low)
	quit()
