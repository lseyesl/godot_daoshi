extends RefCounted
## North of the market. The existing river enters and leaves the basin.
const FIELD=preload("landform.gd")
const WATER=-.89

static func extent(z:float)->float:
	return smoothstep(53.,74.,-z)*(1.-smoothstep(83.,107.,-z))

static func radius(z:float)->float:
	return 5.6+extent(z)*(23.+2.4*sin(z*.41)+1.7*sin(z*.68))

static func shore(x:float,z:float)->float:
	return absf(x-FIELD.river(z))-radius(z)

static func cleared(x:float,z:float,pad:=0.)->bool:
	if z> -48.+pad or z< -111.-pad:return false
	return shore(x,z)<12.+pad or (z> -68.-pad and absf(x+12.)<12.+pad)

static func ground(x:float,z:float,old:float)->float:
	var edge=shore(x,z)
	var access=1.-smoothstep(7.,12.,absf(x+12.))
	access*=smoothstep(-68.,-60.,z)
	var weight=smoothstep(48.,54.,-z)*(1.-smoothstep(102.,111.,-z))
	weight*=maxf(access,1.-smoothstep(3.,12.,edge))
	if weight<=0.:return old
	var bank=-.08+.13*sin(x*.8+z*.35)*smoothstep(59.,68.,-z)
	var bed=-1.7-2.6*extent(z)*smoothstep(1.,9.,-edge)
	var target=lerpf(bed,bank,smoothstep(-1.6,1.6,edge))
	return lerpf(old,target,weight)

static func carve(land):
	# Runtime only. Read the host heights so the blend preserves authored slopes.
	for z in range(-110,-48):
		for x in range(-55,51):
			if not cleared(x,z):continue
			var p=Vector3(x,0,z)
			var old:float=land.data.get_height(p)
			if is_finite(old):land.data.set_height(p,ground(x,z,old))
	land.data.calc_height_range(true)
	# Terrain3D resets the debug texture flag on map upload in an unpainted project.
	land.data.update_maps(0,true,false) # Terrain3DRegion.TYPE_HEIGHT
	land.show_checkered=false
	land.get_collision().update(Vector2i.MAX,true)

static func inside(p:Vector3)->bool:
	# Only open the accessible shore and jetty. Keep the mountain rim closed.
	return p.z>=-75. and p.z< -54. and p.x>=-24. and p.x<=-5. and (p.z>=-64. or absf(p.x+13.)<2.)
