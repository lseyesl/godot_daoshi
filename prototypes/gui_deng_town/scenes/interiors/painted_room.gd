@tool
extends "../parts/joinery/timber.gd"
## Combine authored local-space parts with the existing static room surface.
## All three levels reuse the room shell. Switchable flames remain separate.
const LIBRARY=preload("painted_parts.res")
var parts=[]

func insert_part(id:String,origin:Vector3,scale:=Vector3.ONE)->bool:
	if not LIBRARY.has_meta(id):return false
	parts.append([id,Transform3D(Basis.from_scale(scale),origin)])
	return true

func finish():
	var shell=super.finish()
	if parts.is_empty():return shell
	var arrays=shell.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var uv=arrays[Mesh.ARRAY_TEX_UV]
	if uv==null:
		uv=PackedVector2Array()
		uv.resize(vertices.size())
	var base:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var levels=[base.duplicate(),base.duplicate(),base.duplicate()]
	var ids=PackedStringArray()
	for piece in parts:
		ids.append(piece[0])
		var data=LIBRARY.get_meta(piece[0])
		var tr:Transform3D=piece[1]
		var start=vertices.size()
		vertices.append_array(tr*data[0])
		var normal_transform=Transform3D(tr.basis.inverse().transposed(),Vector3.ZERO)
		var transformed=normal_transform*data[1]
		for i in transformed.size():transformed[i]=transformed[i].normalized()
		normals.append_array(transformed)
		colors.append_array(data[2])
		uv.append_array(data[3])
		for j in 3:
			var indices:PackedInt32Array=data[4][j].duplicate()
			for i in indices.size():indices[i]+=start
			levels[j].append_array(indices)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	# No normal map. The shell-only tangent buffer does not span the added vertices.
	arrays[Mesh.ARRAY_TANGENT]=null
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=levels[0]
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.022:levels[1],.054:levels[2]})
	mesh.surface_set_material(0,shell.surface_get_material(0))
	mesh.set_meta("painted_parts",ids)
	return mesh
