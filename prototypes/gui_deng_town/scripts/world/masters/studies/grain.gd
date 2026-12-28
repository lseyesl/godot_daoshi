extends "../specimen.gd"
## Per-vertex angular position and arc length for the offline bark unwrap.
var grain:Dictionary={}

# Carry each ridge along an entire limb. Rotate by arc length, never by the
# number of intermediate samples, so changing detail cannot twist the bark.
func _fluted(points:Array[Vector3],radii:Array[float],main:bool,sides:int):
	var n=points.size()-1
	var steps=2 if tier<2 and (main or (tier==0 and radii[0]>.13 and points[0].y>1.2)) else 1
	var previous:Array[Vector3]=[]
	var u:=Vector3.RIGHT
	var length:=0.
	var last=points[0]
	mark(Part.TRUNK if main else Part.BRANCH)
	for j in n*steps+1:
		var i=mini(j/steps,n-1)
		var t=float(j-i*steps)/steps
		var a=points[maxi(0,i-1)]
		var b=points[i]
		var c=points[i+1]
		var d=points[mini(i+2,n)]
		var center:Vector3=b.cubic_interpolate(c,a,d,t)
		var axis:Vector3=(b.cubic_interpolate(c,a,d,t+.01)-b.cubic_interpolate(c,a,d,t-.01)).normalized()
		if j==0 and absf(axis.x)>.85:u=Vector3.FORWARD
		u=u.slide(axis).normalized()
		var v=axis.cross(u)
		length+=center.distance_to(last)
		last=center
		# End very thin distant twigs at their true tip, without a hidden ring.
		if j==n*steps and tier>=2:
			grain[center]=Vector2(.5,length)
			for k in sides:
				triangle(previous[k],center,previous[(k+1)%sides],bark)
			continue
		var radius=lerpf(radii[i],radii[i+1],t)
		var ring:Array[Vector3]=[]
		var twist=.15*length+.19*sin(2.7*length) if main else .2*length
		for k in sides:
			var angle=TAU*k/sides+twist
			var rib=1.+.046*cos(3.*angle+.42*length)
			if main and tier<2:
				rib+=.064*cos(8.*(angle-twist)+.26*sin(4.*length))
			ring.append(center+(u*cos(angle)+v*sin(angle))*radius*rib)
			grain[ring[k]]=Vector2(float(k)/sides,length)
		if j:
			for k in sides:
				var q=(k+1)%sides
				var tint=shade(bark,.97+.105*sin(3.*k+.53*length))
				triangle(previous[k],ring[k],previous[q],tint)
				triangle(previous[q],ring[k],ring[q],tint)
				if j==n*steps:triangle(center,ring[q],ring[k],tint)
		previous=ring
