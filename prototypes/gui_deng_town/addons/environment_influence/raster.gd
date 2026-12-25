@tool
extends RefCounted

## Write maxima only. XZ coordinates are metres relative to the map owner.
static func segment(image: Image, origin: Vector2, step: float, a: Vector2, b: Vector2,
		radius: float, weight: Vector3, core := 0.10) -> void:
	var reach := Vector2.ONE*radius
	var lo := Vector2i(((a.min(b)-reach-origin)/step).floor()).max(Vector2i.ZERO)
	var hi := Vector2i(((a.max(b)+reach-origin)/step).ceil()).min(image.get_size())
	for y in range(lo.y,hi.y):
		for x in range(lo.x,hi.x):
			var p := origin+Vector2(x+0.5,y+0.5)*step
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
			if d >= radius:
				continue
			var v := weight*(1.0-smoothstep(core,radius,d))
			var c := image.get_pixel(x,y)
			image.set_pixel(x,y,Color(maxf(c.r,v.x),maxf(c.g,v.y),maxf(c.b,v.z),c.a))

static func shelter(image: Image, origin: Vector2, step: float, poly: PackedVector2Array) -> void:
	var bounds := Rect2(poly[0],Vector2.ZERO)
	for v in poly:
		bounds = bounds.expand(v)
	var lo := Vector2i(((bounds.position-origin)/step).floor()).max(Vector2i.ZERO)
	var hi := Vector2i(((bounds.end-origin)/step).ceil()).min(image.get_size())
	for y in range(lo.y,hi.y):
		for x in range(lo.x,hi.x):
			if Geometry2D.is_point_in_polygon(origin+Vector2(x+0.5,y+0.5)*step,poly):
				var c := image.get_pixel(x,y)
				c.a = 0
				image.set_pixel(x,y,c)
