extends RefCounted
## Bend only the top of a closed shell. Preserve the wall plates, footprint,
## door height, vertex colours and the walkable shop / inn scene resources.
static func deform(mesh:ArrayMesh,bounds:AABB,grade:int)->ArrayMesh:
	if grade==0:return mesh
	var data=mesh.surface_get_arrays(0)
	var vertices=data[Mesh.ARRAY_VERTEX]
	var size=bounds.size
	var top=bounds.end.y
	var drop=[0.,.10,.62,1.18][grade]
	for i in vertices.size():
		var p=vertices[i]
		var roof=smoothstep(top-2.18,top-.84,p.y)
		if roof==0:continue
		var q=(p-bounds.get_center())/size
		var sag=1.-smoothstep(.075,.39,Vector2(q.x-.23,q.z+.1).length())
		vertices[i].y-=drop*roof*(sag+.085*sin(p.x*5.))
	data[Mesh.ARRAY_VERTEX]=vertices
	var rebuilt=ArrayMesh.new()
	rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var tool=SurfaceTool.new()
	tool.create_from(rebuilt,0)
	tool.set_material(mesh.surface_get_material(0))
	tool.generate_normals()
	return tool.commit()
