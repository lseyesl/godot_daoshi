@tool
extends RefCounted
## Bake unindexed detailed trees. UV = horizontal density gradient, UV2.y = sky.
const N := 32
const LAYER := N*N

static func bake(source:ArrayMesh, radius := .42) -> ArrayMesh:
	var a := compute(source.surface_get_arrays(0),source.get_aabb(),radius)
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	result.surface_set_material(0,source.surface_get_material(0))
	return result

static func compute(a:Array,bounds:AABB,radius:float) -> Array:
	var points:PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var tags:PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	assert(tags.size()==points.size() and a[Mesh.ARRAY_INDEX]==null)
	var step := maxf(radius,bounds.size[bounds.size.max_axis_index()]/(N-7))
	var origin := bounds.position - Vector3.ONE*3.*step
	var density := PackedFloat32Array()
	density.resize(N*LAYER)
	# Area weighting avoids bias towards densely tessellated willow tassels.
	for i in range(0,points.size(),3):
		if tags[i].x<1.5: continue
		var p := points[i]
		var q := points[i+1]
		var r := points[i+2]
		var area := (q-p).cross(r-p).length()*.5/(step*step)
		var cell := ((p+q+r)/3.-origin)/step
		var center := Vector3i(cell.round())
		for y in range(-1,2):
			for z in range(-1,2):
				for x in range(-1,2):
					var v := center+Vector3i(x,y,z)
					var w := maxf(0.,1.-cell.distance_squared_to(Vector3(v))*.33)
					density[v.x+N*v.z+LAYER*v.y] += area*w*w*.25
	var field := PackedVector3Array()
	field.resize(density.size())
	for z in range(1,N-1):
		for x in range(1,N-1):
			var cover := 0.
			for y in range(N-1,-1,-1):
				var j := x+z*N+y*LAYER
				var gradient := Vector2(density[j-1]-density[j+1],density[j-N]-density[j+N])
				gradient /= .32+gradient.length()
				field[j] = Vector3(gradient.x,1./(1.+.54*(cover+.5*density[j])),gradient.y)
				cover += density[j]
	var uv := PackedVector2Array()
	uv.resize(points.size())
	var cache := {}
	for i in points.size():
		var p := points[i]
		if not cache.has(p):
			var cell := (p-origin)/step
			var base := Vector3i(cell)
			var f := cell-Vector3(base)
			var k := base.x+base.z*N+base.y*LAYER
			var lo := field[k].lerp(field[k+1],f.x).lerp(field[k+N].lerp(field[k+N+1],f.x),f.z)
			k += LAYER
			var hi := field[k].lerp(field[k+1],f.x).lerp(field[k+N].lerp(field[k+N+1],f.x),f.z)
			cache[p] = lo.lerp(hi,f.y)
		var value:Vector3 = cache[p]
		# Explicitly mapped sprays keep their atlas coordinates.
		uv[i] = a[Mesh.ARRAY_TEX_UV][i] if tags[i].x>=4. else Vector2(value.x,value.z)
		tags[i].y = value.y
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = tags
	return a
