extends RefCounted
## Bake the old scholar tree into the gap between two-storey lots 13 and 2.
## Local X reaches the eaves at -3.02 m and +1.87 m; the east roof turns
## 3 degrees. Give the crown room along the lane without narrowing its roots.
static func _bend(p: Vector3) -> Vector3:
	var t := smoothstep(1.9, 2.75, p.y)
	var z := 1.16*p.z - .22*p.x
	var x := .36*p.x + .13*tanh(p.x) - .36 + .035*z
	return p.lerp(Vector3(x, p.y, z), t)

static func fit(mesh: ArrayMesh) -> ArrayMesh:
	var result := ArrayMesh.new()
	var data := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	assert(mesh.get_surface_count() == 1 and data[Mesh.ARRAY_INDEX] == null)
	for i in points.size():
		points[i] = _bend(points[i])
	# Masters use flat, unindexed triangles. Recompute the actual face normals
	# after bending, retaining the original winding and all brush/cord tags.
	for i in range(0, points.size(), 3):
		var n := (points[i+2]-points[i]).cross(points[i+1]-points[i])
		if n.length_squared() < 1e-16: continue
		n = n.normalized()
		for j in 3:
			normals[i+j] = n
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = normals
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	result.surface_set_material(0, mesh.surface_get_material(0))
	result.custom_aabb = result.get_aabb().grow(.55)
	return result
