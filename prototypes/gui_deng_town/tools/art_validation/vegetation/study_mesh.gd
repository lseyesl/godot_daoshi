extends RefCounted
## Offline processing for the four study packs. Working from the unindexed
## triangle stream lets the UV seam share normals with the rest of the trunk.
const V=Mesh.ARRAY_VERTEX
const N=Mesh.ARRAY_NORMAL
const C=Mesh.ARRAY_COLOR
const T=Mesh.ARRAY_TEX_UV
const P=Mesh.ARRAY_TEX_UV2

static func finish(raw:ArrayMesh,grain:Dictionary)->ArrayMesh:
	var data=raw.surface_get_arrays(0)
	var normals:Dictionary={}
	var tints:Dictionary={}
	var points:PackedVector3Array=data[V]
	for i in points.size():
		if data[P][i].x>1.:continue
		var p=points[i]
		var j=i-i%3
		# Weight by corner angle so a diagonal across a quad has no bias.
		var u:Vector3=points[j+(i+1)%3]-p
		var v:Vector3=points[j+(i+2)%3]-p
		var weight=u.angle_to(v)
		normals[p]=normals.get(p,Vector3.ZERO)+data[N][i]*weight
		tints[p]=tints.get(p,Color(0,0,0,0))+data[C][i]*weight
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(0,points.size(),3):
		var wood=data[P][j].x<=1.
		var mapped=wood and grain.has(points[j]) and grain.has(points[j+1]) and grain.has(points[j+2])
		for i in range(j,j+3):
			var p=points[i]
			var normal:Vector3=data[N][i]
			var tint:Color=data[C][i]
			var uv:Vector2=data[T][i]
			if wood:
				var n:Vector3=normals[p].normalized()
				if n.dot(normal)>0.:normal=n
				var average:Color=tints[p]
				if average.a>.001:tint=average/average.a
			if mapped:
				uv=grain[p]
				# Unwrap around the first corner, not around a fixed meridian.
				uv.x+=roundf(grain[points[j]].x-uv.x)
				uv.y+=1. # zero is reserved for unmapped roots and end caps
			tool.set_normal(normal)
			tool.set_color(tint)
			tool.set_uv(uv)
			tool.set_uv2(data[P][i])
			tool.add_vertex(p)
	tool.index()
	return tool.commit()

# Match full corner attributes, including wind weight and lighting. Never
# merge brushes merely because their anchor or screen position coincides.
static func triangles(mesh:ArrayMesh)->Dictionary:
	var a=mesh.surface_get_arrays(0)
	var corners=[]
	for i in mesh.surface_get_array_len(0):
		corners.append([a[V][i],a[N][i],a[C][i],a[T][i],a[P][i]])
	var index:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var counts={}
	for i in range(0,index.size(),3):
		var key=[corners[index[i]],corners[index[i+1]],corners[index[i+2]]]
		counts[key]=counts.get(key,0)+1
	return counts

static func emit(tool:SurfaceTool,triangle:Array,lane:float):
	for corner in triangle:
		tool.set_normal(corner[1])
		tool.set_color(corner[2])
		tool.set_uv(corner[3])
		tool.set_uv2(corner[4]+Vector2(lane,0.))
		tool.add_vertex(corner[0])

# The marker stays inside the original wind part's half-integer boundaries.
# Only distinct triangles are dithered. Shared triangles are opaque throughout.
static func transition(fine:ArrayMesh,coarse:ArrayMesh)->ArrayMesh:
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a=triangles(fine)
	var b=triangles(coarse)
	for tri in a:
		var both=mini(a[tri],b.get(tri,0))
		for j in both:emit(tool,tri,0.)
		if both:b[tri]-=both
		for j in a[tri]-both:emit(tool,tri,.25)
	for tri in b:
		for j in b[tri]:emit(tool,tri,-.25)
	tool.index()
	var result=tool.commit()
	result.surface_set_material(0,fine.surface_get_material(0))
	result.custom_aabb=fine.custom_aabb
	result.resource_name=fine.resource_name+" transition"
	return result
