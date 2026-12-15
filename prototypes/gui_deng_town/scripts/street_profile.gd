extends RefCounted

static func width_at(p:Vector2,half:float)->float:
	var market=1.-smoothstep(1.2,5.8,p.distance_to(Vector2(-5.,11.)))
	var junction=1.-smoothstep(.6,3.6,p.distance_to(Vector2(-13.,3.)))
	return half+.64*market+.22*junction

static func drains(routes:Array)->Array:
	return preload("res://addons/procedural_paths/street.gd").drains(routes,width_at,Vector2i(1,1))

# Preserve the navigable grade on embankments, clear actual terrain on high spots.
static func surface(p:Vector2,land)->float:
	var planned=preload("res://terrain/terraces.gd").street(p.x,p.y)+.016
	var y=ground(p,land)
	return maxf(planned,y+.047) if is_finite(y) else planned

# Terrain3D in this project snaps get_height to the lower grid corner.
# Interpolate the metre grid locally. Leave tree placement and saves alone.
static func ground(p:Vector2,land)->float:
	if not land.terrain:return land.height(p.x,p.y)
	var step=land.terrain.vertex_spacing
	var origin=(p/step).floor()*step
	var t=(p-origin)/step
	var a=land.height(origin.x,origin.y)
	var b=land.height(origin.x+step,origin.y)
	var c=land.height(origin.x,origin.y+step)
	var d=land.height(origin.x+step,origin.y+step)
	return lerpf(lerpf(a,b,t.x),lerpf(c,d,t.x),t.y)
