extends RefCounted
## Temporary XZ lookup for placing small props on the finished paving, including
## intersections. Paving has no vertical faces. Ignore the retaining wall below.
var bins={}

func _init(mesh:Mesh):
	var points=mesh.get_faces()
	for i in range(0,points.size(),3):
		var a=points[i]
		var b=points[i+1]
		var c=points[i+2]
		var lo=a.min(b).min(c).floor()
		var hi=a.max(b).max(c).floor()
		var face=[Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z),Plane(a,b,c)]
		for x in range(int(lo.x),int(hi.x)+1):
			for z in range(int(lo.z),int(hi.z)+1):
				var key=Vector2i(x,z)
				if not bins.has(key):bins[key]=[]
				bins[key].append(face)

func sample(p:Vector2)->Vector4:
	var best=Vector4(0,1,0,-INF)
	for face in bins.get(Vector2i(p.floor()),[]):
		if not Geometry2D.point_is_inside_triangle(p,face[0],face[1],face[2]):continue
		var plane:Plane=face[3]
		var n=plane.normal
		if n.y<.5:continue
		var height=(plane.d-n.x*p.x-n.z*p.y)/n.y
		if height>best.w:best=Vector4(n.x,n.y,n.z,height)
	return best

func frame(p:Vector2,dir:Vector2,reach:float)->Transform3D:
	var contact=sample(p)
	if not is_finite(contact.w):return Transform3D()
	var up=Vector3(contact.x,contact.y,contact.z)
	var along=Vector3(dir.x,0,dir.y)
	along.y=-along.dot(up)/up.y
	# Do not balance a long stone on a single corner at a junction.
	for end in [-1.,1.]:
		var edge=sample(p+dir*reach*end)
		if absf(edge.w-contact.w-along.y*reach*end)>.03:return Transform3D()
	var basis=Basis(along.normalized(),up,along.cross(up).normalized())
	return Transform3D(basis,Vector3(p.x,contact.w,p.y))
