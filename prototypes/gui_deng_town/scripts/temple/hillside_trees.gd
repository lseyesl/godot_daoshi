extends "res://scripts/world/town_trees.gd".TownGrove
## The mountain has its own census and weather source. It shares the town's
## cached meshes, canopy-distance LOD and dithered handoff.
const PINE := 0
const GINKGO := 3
# Measured from the waterfall pavilion. Move the two edge-on trees onto
# wider ledges so their long boughs can fan across the skyline.
const PAVILION_PINES := {
	Vector2i(7165,-3297): Vector4(73.55,-32.1,.89,-1.21),
	Vector2i(7987,-3730): Vector4(79.25,-36.85,1.07,1.78)
}

class MountainWind extends "res://addons/vegetation_wind/wind.gd":
	var forest
	func strength(value:float):
		super.strength(value)
		forest.strength(value)

func attach(hill):
	name="MountainTrees"
	hill.add_child(self)
	var weather=MountainWind.new()
	weather.forest=self
	hill.wind=weather

func register_tree(model:MeshInstance3D,kind:int):
	model.set_meta("master_kind",kind)
	var sites=preload("res://scripts/world/masters/studies/placements.gd")
	sites.apply(model)
	track(model,kind)

func pine(land,root:Vector3,yaw:float,width:float,height:float,label:String,authored:=false):
	# The longest bough points toward local -X. On steep faces turn it
	# downslope, keeping a little of the original variation in heading.
	if not authored:
		var dx:float=land.height(root.x+1.,root.z)-land.height(root.x-1.,root.z)
		var dz:float=land.height(root.x,root.z+1.)-land.height(root.x,root.z-1.)
		var slope:=Vector2(dx,dz).length()
		if is_finite(slope) and slope>1.4:
			yaw=atan2(-dz,dx)+.48*sin(yaw)
			width*=lerpf(1.,.76,smoothstep(1.4,4.,slope))
	# Narrow ledges grow shorter trees, not tall poles with pinched crowns.
	height=minf(height,1.78*width)
	var model:=MeshInstance3D.new()
	model.name=label
	add_child(model,true)
	model.transform=Transform3D(Basis(Vector3.UP,yaw).scaled_local(Vector3(width,height,width)),root)
	register_tree(model,PINE)

# Keep the six authored anchors and their collision bodies. The courtyard
# ginkgo is the only warm accent. Turn the pines' long arm away from roofs.
func courtyard(temple):
	for entry in [
		["temple_old_tree",GINKGO, .66, .97, -78.],
		["temple_old_tree2",PINE, .77, 1.14, 172.],
		["temple_rear_tree_short",PINE, .63, .83, -137.],
		["temple_rear_tree_tall",PINE, .96, 1.35, -15.],
		["temple_rear_tree_short2",PINE, .64, .88, 38.],
		["temple_rear_tree_tall2",PINE, .82, 1.26, 145.]
	]:
		var model:MeshInstance3D=temple.get_node(entry[0]+"/Visual")
		model.position.y=-.08
		model.rotation.y=deg_to_rad(entry[4])
		model.scale=Vector3(entry[2],entry[3],entry[2])
		register_tree(model,entry[1])

	# Outer court, inside the wall. Keep the path to the basin, screen and
	# gate clear. Both arms reach outward along the wall, away from the gate.
	for entry in [
		[Vector3(106.6,31.92,-13.3), 1.62, .83, 1.22],
		[Vector3(106.4,31.92,-41.9), -1.46, .74, 1.04]
	]:
		var root:Vector3=entry[0]
		pine(null,root,entry[1],entry[2],entry[3],"GatePine",true)
		get_parent().collider(root+Vector3.UP*1.05,Vector3(.54,2.1,.54),0.)

func hillside(hill,land,sites):
	# The game uses the rendered Terrain3D heightfield, not the continuous
	# design surface. Keep downhill crowns and roots out of switchbacks.
	var accepted:Array[Vector2]=[]
	for site in sites:
		var p:Vector3=site[0]
		var size:float=site[1]
		var yaw:=float(site[2])
		var key:=Vector2i(roundi(p.x*100.),roundi(p.z*100.))
		var authored:=PAVILION_PINES.has(key)
		if authored:
			var layout:Vector4=PAVILION_PINES[key]
			p.x=layout.x
			p.z=layout.y
			size=layout.z
			yaw=layout.w
		var pos:=Vector2(p.x,p.z)
		var gap:float=hill.field.nearest(pos,hill.field.trail,true).x
		if gap<2.25 or accepted.any(func(q):return q.distance_squared_to(pos)<10.):continue
		if hill.bank_roots.any(func(q):return Vector2(q.x,q.z).distance_squared_to(pos)<10.):continue
		var h:float=land.height(p.x,p.z)
		if is_finite(h):p.y=h
		p.y-=.18
		var width:=minf((.88 if authored else .72)*size,(gap-.75)/4.85)
		accepted.append(pos)
		pine(land,p,yaw,width,size,"SlopePine",authored)
