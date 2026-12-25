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

static func cover_mesh(kind: int, detailed := false) -> Mesh:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = [Color("80796b"),Color("394429"),Color("a07239"),Color("46454a")][kind]
	if detailed and kind in [1,2]:
		return _foliage(kind,mat)
	if kind == 3:
		var shard := BoxMesh.new()
		shard.size = Vector3(0.18,0.042,0.115)
		if detailed:
			shard.subdivide_width = 4
			var arrays := shard.get_mesh_arrays()
			var points:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals:PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in points.size():
				points[i].y += .032*pow(points[i].x/.09,2)
				normals[i].x -= normals[i].y*.064*points[i].x/(.09*.09)
				normals[i] = normals[i].normalized()
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_TANGENT] = null
			arrays[Mesh.ARRAY_VERTEX] = points
			var bent := ArrayMesh.new()
			bent.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			bent.surface_set_material(0,mat)
			return bent
		shard.material = mat
		return shard
	var shape := SphereMesh.new()
	shape.radial_segments = 11 if detailed else 7
	shape.rings = 5 if detailed else 3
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

static func _foliage(kind:int,mat:StandardMaterial3D) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	st.set_material(mat)
	for i in (18 if kind==1 else 5):
		var dir := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var wide := dir.cross(Vector3.UP)*(.048 if kind==1 else .027)
		var base := dir*(.011*i if kind==1 else .008*i)
		var tip := base+dir*.077+Vector3.UP*(.077+.018*(i%3) if kind==1 else .012)
		var centre := (base+tip)*.5
		var fold := centre+Vector3.UP*.017
		for side in [-1,1]:
			st.set_color(Color.WHITE.darkened(.08*(i%4)+(.13 if side<0 else 0.)))
			var wing:Vector3 = centre+wide*side
			var verts := [base,fold,wing,fold,tip,wing]
			if side<0: verts.reverse()
			for point in verts: st.add_vertex(point)
	st.generate_normals()
	return st.commit()
