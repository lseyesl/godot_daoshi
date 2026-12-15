extends RefCounted
## XZ in metres. Use the same segments for the stone kerbs and their damp footprint.
const FIELD = preload("res://terrain/terraces.gd")
const PLAN = preload("res://terrain/plan.gd")
const BOUNDS = Vector4(-16,-32,40,48)
const STEP = .25

static func gutters() -> Array:
	var lines = []
	for route in PLAN.ROADS.slice(0,3):
		var pts = route[2]
		for j in range(1,pts.size()):
			if route == PLAN.ROADS[1] and j == 1: continue
			var a = Vector2(pts[j-1][0],pts[j-1][1])
			var b = Vector2(pts[j][0],pts[j][1])
			var dir = (b-a).normalized()
			var count = floori(a.distance_to(b)/.51)-3
			if count <= 0: continue
			for side in [-1,1]:
				var start = a + side*dir.orthogonal()*(route[1]*.5-.12) + dir*1.02
				lines.append([start,dir,count])
	return lines

static func bake() -> Image:
	var size = Vector2i(BOUNDS.z/STEP,BOUNDS.w/STEP)
	var origin = Vector2(BOUNDS.x,BOUNDS.y)
	var image = Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
	# Rasterize only the bounding rectangle of each run. Overlaps take the wetter value.
	for line in gutters():
		var a:Vector2 = line[0] - line[1]*.255
		var b:Vector2 = a + line[1]*(line[2]*.51)
		var lo = Vector2i(((a.min(b)-origin-Vector2.ONE)/STEP).floor()).max(Vector2i.ZERO)
		var hi = Vector2i(((a.max(b)-origin+Vector2.ONE)/STEP).ceil()).min(size)
		for y in range(lo.y,hi.y):
			for x in range(lo.x,hi.x):
				var p = origin + Vector2(x+.5,y+.5)*STEP
				var d = p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
				image.set_pixel(x,y,Color(maxf(image.get_pixel(x,y).r,1.-smoothstep(.1,.85,d)),0,0))
	for y in size.y:
		var z = origin.y+(y+.5)*STEP
		var banks = FIELD.banks(z)
		for x in size.x:
			var p = Vector2(origin.x+(x+.5)*STEP,z)
			var edge = mini(mini(x,y),mini(size.x-1-x,size.y-1-y))
			var river = 1.-smoothstep(.1,4.,absf(p.x-clampf(p.x,banks.x,banks.y)))
			var q = (p-Vector2(-3,-8.5)).abs()-Vector2(3,4.5)
			var dist = q.max(Vector2.ZERO).length()+minf(maxf(q.x,q.y),0.)
			var wall = 1.-smoothstep(.05,.85,absf(dist))
			if p.x > -1.: wall *= smoothstep(.7,1.2,absf(z+8.5))
			var drain = image.get_pixel(x,y).r
			var yard = 1.-smoothstep(1.,4.,p.distance_to(Vector2(-8,-9)))
			var values = Color(.08+.62*river+.45*drain,.08+.46*river+.57*yard+.22*drain,.65*wall+.26*drain)
			values.a = smoothstep(-.48,.12,dist)
			image.set_pixel(x,y,values.clamp()*smoothstep(0.,6.,edge))
	return image
