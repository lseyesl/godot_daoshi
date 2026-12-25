extends RefCounted
## Piecewise linear centreline. Keep junctions fixed while the outer bays widen.
static func centreline(points:Array,height:Callable)->Curve3D:
	var curve=Curve3D.new()
	for at in points:curve.add_point(Vector3(at[0],height.call(at[0],at[1]),at[1]))
	return curve

static func drains(routes:Array,width_at:Callable,skip:=Vector2i(-1,-1))->Array:
	var lines=[]
	var junctions=[]
	var uses={}
	for route in routes:
		for pt in route[2]:
			var vertex=Vector2(pt[0],pt[1])
			uses[vertex]=uses.get(vertex,0)+1
			if uses[vertex]==2:junctions.append(vertex)
	for index in routes.size():
		var route=routes[index]
		var pts=route[2]
		for j in range(1,pts.size()):
			if Vector2i(index,j)==skip:continue
			var a=Vector2(pts[j-1][0],pts[j-1][1])
			var b=Vector2(pts[j][0],pts[j][1])
			var dir=(b-a).normalized()
			var count=floori(a.distance_to(b)/.51)-3
			if count<=0:continue
			for side in [-1,1]:
				var last=a+dir*.765
				last+=side*dir.orthogonal()*(width_at.call(last,route[1]*.5)-.12)
				for k in count:
					var next=a+dir*(1.275+.51*k)
					next+=side*dir.orthogonal()*(width_at.call(next,route[1]*.5)-.12)
					var midpoint=(last+next)*.5
					if not junctions.any(func(pt):return midpoint.distance_squared_to(pt)<4.41):
						lines.append([midpoint,(next-last).normalized(),1])
					last=next
	return lines
