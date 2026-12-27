extends RefCounted

static func width_at(p:Vector2,half:float)->float:
	var market=1.-smoothstep(1.2,5.8,p.distance_to(Vector2(-5.,11.)))
	var junction=1.-smoothstep(.6,3.6,p.distance_to(Vector2(-13.,3.)))
	return half+.64*market+.22*junction

static func drains(routes:Array)->Array:
	return preload("res://addons/procedural_paths/street.gd").drains(routes,width_at,Vector2i(1,1))

# Preserve the navigable grade on embankments, clear actual terrain on high spots.
static func surface(p:Vector2,land,grid:Grid=null)->float:
	var planned=preload("res://terrain/terraces.gd").street(p.x,p.y)+.016
	# The pharmacy lane descends to the lake shelf behind the shops.
	if p.x< -10. and p.y< -51.:
		# Follow the contour around the rear workbench. Fall along the lane,
		# with a shallow crossfall at the outer edge above the lake shelf.
		var bench=clampf((-p.x-16.)*.196,0.,1.62)
		var shoulder=maxf(-p.y-57.5,0.)*.133*smoothstep(17.,23.,-p.x)
		# The fallback bank stays high until Z -52.3. Delay the outer bend
		# so the ground clearance clamp cannot introduce a break in grade.
		var start=51. if land.terrain else 51.+1.25*smoothstep(23.,26.,-p.x)
		planned=lerpf(planned,bench,smoothstep(start,56.5,-p.y))+shoulder
	var y=ground(p,land,grid)
	return maxf(planned,y+.047) if is_finite(y) else planned

# One paving pass only. Adjacent samples share four corners, but use
# different interpolation weights. Never cache continuous fallback heights.
class Grid:
	var cells: Dictionary[Vector2, PackedFloat64Array] = {}

# Terrain3D in this project snaps get_height to the lower grid corner.
# Interpolate the metre grid locally. Leave tree placement and saves alone.
static func ground(p:Vector2,land,grid:Grid=null)->float:
	if not land.terrain:return land.height(p.x,p.y)
	var step:float=land.terrain.vertex_spacing
	var origin:Vector2=(p/step).floor()*step
	var t:Vector2=(p-origin)/step
	if grid and grid.cells.has(origin):
		var cell := grid.cells[origin]
		return lerpf(lerpf(cell[0],cell[1],t.x),lerpf(cell[2],cell[3],t.x),t.y)
	var a=land.height(origin.x,origin.y)
	var b=land.height(origin.x+step,origin.y)
	var c=land.height(origin.x,origin.y+step)
	var d=land.height(origin.x+step,origin.y+step)
	if grid:grid.cells[origin]=PackedFloat64Array([a,b,c,d])
	return lerpf(lerpf(a,b,t.x),lerpf(c,d,t.x),t.y)
