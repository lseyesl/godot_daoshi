extends RefCounted

static func jitter(rng: RandomNumberGenerator, centre: Vector2, radius: Vector2) -> Vector2:
	return centre + Vector2(rng.randf_range(-radius.x,radius.x), rng.randf_range(-radius.y,radius.y))

static func available(grid: Dictionary, p: Vector2, spacing: float) -> bool:
	var cell := Vector2i((p/spacing).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			for other in grid.get(cell+Vector2i(x,y), []):
				if p.distance_squared_to(other) < spacing*spacing:
					return false
	return true

static func fits(point: Vector2, obstacles: Array, padding: float, band: float) -> bool:
	var near := band <= 0
	for poly in obstacles:
		if Geometry2D.is_point_in_polygon(point,poly):
			return false
		for i in poly.size():
			var closest := Geometry2D.get_closest_point_to_segment(point,poly[i-1],poly[i])
			var d := point.distance_squared_to(closest)
			if d < padding*padding:
				return false
			if d <= (padding+band)*(padding+band):
				near = true
	return near

static func cover_mesh(kind: int) -> Mesh:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = [Color("80796b"),Color("394429"),Color("a07239"),Color("46454a")][kind]
	if kind == 3:
		var shard := BoxMesh.new()
		shard.size = Vector3(0.18,0.042,0.115)
		shard.material = mat
		return shard
	var shape := SphereMesh.new()
	shape.radial_segments = 7
	shape.rings = 3
	shape.radius = [0.18,0.28,0.11][kind]
	shape.height = [0.22,0.045,0.018][kind]
	shape.material = mat
	if kind in [1,2]:
		var leaf := SurfaceTool.new()
		leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
		leaf.append_from(shape,0,Transform3D(Basis.from_scale(Vector3(1,1,0.41 if kind==2 else 0.65)),Vector3.ZERO))
		leaf.set_material(mat)
		return leaf.commit()
	return shape
