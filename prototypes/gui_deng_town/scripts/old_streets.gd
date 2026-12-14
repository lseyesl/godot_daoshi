extends "res://scripts/landscape_builder.gd"
var templates := {}
var wheel := Node3D.new()
const HOUSE = [
	preload("res://scenes/buildings/shuttered_single_house.tscn"),
	preload("res://scenes/buildings/shuttered_tall_house.tscn"),
	preload("res://scenes/buildings/grain_store.tscn"),
	preload("res://scenes/buildings/riverside_tea_shop.tscn"),
	preload("res://scenes/buildings/paper_workshop.tscn")]
func _ready():
	rng.seed=2183
	# Swap the small paper stall with lot 30 so the original walk-in
	# workshop fits, with its door facing the lane behind the inn.
	var shop=HOUSE[4].instantiate()
	shop.name="PaperLanternWorkshop"
	shop.position=Vector3(-7.25,0,-1.45)
	shop.rotation.y=PI
	add_child(shop)
	var shelter=preload("res://scenes/buildings/ferry_waiting_shelter.tscn").instantiate()
	shelter.name="FerryWaitingShelter"
	shelter.position=Vector3(11,-.13,-29.6)
	shelter.rotation.y=PI
	add_child(shelter)
	for building in PLAN.BUILDINGS:
		if building.id not in [1,30]: house(building)
	streets()
	detail()
	mill()
	finish()

# Bake the non-uniform fit into render transforms only. Use a solid box for
# each locked house so small props and eaves cannot snag the camera.
func template(kind):
	if templates.has(kind):return templates[kind]
	var house_root=HOUSE[kind].instantiate()
	var bounds=AABB()
	var parts=[]
	for mesh in house_root.find_children("*","MeshInstance3D",true,false):
		if not mesh.mesh or not mesh.visible:continue
		var tr=mesh.transform
		var parent=mesh.get_parent()
		while parent!=house_root:
			tr=parent.transform*tr
			parent=parent.get_parent()
		var box=tr*mesh.get_aabb()
		bounds=box if parts.is_empty() else bounds.merge(box)
		parts.append([mesh.mesh,tr])
	templates[kind]=[bounds,parts]
	house_root.free()
	return templates[kind]

func house(b):
	var corners=[]
	for a in b.outline:corners.append(Vector2(a[0],a[1]))
	plots.append(PackedVector2Array(corners))
	var c=(corners[0]+corners[2])*.5
	var axis=corners[1]-corners[0]
	var w=axis.length()
	var l=corners[2].distance_to(corners[1])
	var yaw=-axis.angle()
	var kind=[0,1,2,3][b.id%4]
	if b.id==2:kind=1
	if b.id==6:kind=0
	var part=template(kind)
	var limits:AABB=part[0]
	var h=FIELD.street(c.x,c.y)
	for v in corners:h=maxf(h,FIELD.street(v.x,v.y))
	var base=Vector3(c.x,h,c.y)
	var factor=Vector3(w/limits.size.x,clampf((w+l)*.094,.77,1.14),l/limits.size.z)
	var tr=Transform3D(Basis(Vector3.UP,yaw).scaled_local(factor),base)
	tr.origin-=tr.basis*Vector3(limits.get_center().x,limits.position.y,limits.get_center().z)
	for m in part[1]:stamp(m[0],tr*m[1])
	var tall=limits.size.y*factor.y*.8
	block(base-Vector3.UP*1.55,Vector3(w*.92,3.2,l*.92),"514e46",yaw)
	collider(base+Vector3.UP*(tall-3)*.5,Vector3(.87*w,tall+3,.87*l),yaw)
	if b.id%3==0 or b.id<7:
		var near=Vector2(999,999)
		for route in PLAN.ROADS:
			for j in range(1,route[2].size()):
				var a=route[2][j-1]
				var z=route[2][j]
				var q=Geometry2D.get_closest_point_to_segment(c,Vector2(a[0],a[1]),Vector2(z[0],z[1]))
				if c.distance_to(q)<c.distance_to(near):near=q
		var dir=Vector3(near.x-c.x,0,near.y-c.y).normalized()
		var p=base+dir*(minf(w,l)*.5+.12)+Vector3.UP*2.25
		lantern(p)

func streets():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for idx in PLAN.ROADS.size():
		var route=PLAN.ROADS[idx]
		var pts=route[2]
		var half=route[1]*.5
		for i in range(1,pts.size()):
			var a=Vector2(pts[i-1][0],pts[i-1][1])
			var b=Vector2(pts[i][0],pts[i][1])
			var dir=(b-a).normalized()
			if idx==1 and i==1:
				pave(st,a,Vector2(4.5,a.y),half,idx)
				pave(st,Vector2(11.5,b.y),b,half,idx)
			else:
				pave(st,a-dir*.46,b+dir*.46,half,idx)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	st.generate_normals()
	var model=MeshInstance3D.new()
	model.mesh=st.commit()
	add_child(model)
	model.set_meta("module_id","street")
	model.create_trimesh_collision()
	# Quay, mooring posts and ferry landing.
	for x in [4.35,11.65]:
		for z in range(-48,14):
			if z in range(-24,-20) or (x>8 and (z>-34 and z< -26 or z>7)):continue
			block(Vector3(x,-.57,z),Vector3(.44,1.24,1.),"615f54")
			if z%4==0:
				block(Vector3(x,.44,z),Vector3(.21,1.,.21),"47382c")
			block(Vector3(x,.79,z),Vector3(.13,.13,1.),"523d2e")
	for z in range(13):
		block(Vector3(11.1,-.07,-32+z*.42),Vector3(4.4,.2,.4),"61452d",0,true)
	for x in [9.2,12.8]:
		for z in [-32,-27]:block(Vector3(x,-.55,z),Vector3(.24,1.9,.24),"42352a")

func pave(st,a,b,half,idx):
	var side=(b-a).normalized().orthogonal()
	var n=ceili(a.distance_to(b)/.64)
	for j in n:
		var cols=4 if j%2 else 3
		var p=a.lerp(b,float(j)/n)
		var q=a.lerp(b,float(j+1)/n)
		for k in cols:
			var u=side*half*(2.*k/cols-1)
			var v=side*half*(2.*(k+1)/cols-1)
			var tint=Color("827865").darkened(rng.randf_range(.04,.33))
			st.set_color(tint)
			for pt in [p+u,p+v,q+u,p+v,q+v,q+u]:
				st.add_vertex(Vector3(pt.x,FIELD.street(pt.x,pt.y)+.016+idx*.002,pt.y))

func mill():
	add_child(wheel)
	wheel.position=Vector3(33,1.12,6.75)
	for i in 12:
		var arm=MeshInstance3D.new()
		var mesh=BoxMesh.new()
		mesh.size=Vector3(.18,1.9,.15)
		mesh.material=blocks["47382c"].material
		arm.mesh=mesh
		wheel.add_child(arm)
		arm.rotation.z=i*TAU/12
		arm.position=arm.basis.y*.93
		var paddle=MeshInstance3D.new()
		paddle.mesh=mesh
		arm.add_child(paddle)
		paddle.position.y=.9
		paddle.rotation.x=PI/2
		paddle.scale=Vector3(3.,.52,1.)
	block(Vector3(33,1.12,5.2),Vector3(.27,.27,3.4),"47382c")

func _process(dt):
	wheel.rotate_z(-dt*.32)

# Reserve the junctions and clue courtyard before adding blind corners.
func clear_space(p,margin):
	if absf(p.x-8)<5. or (p.x>-12 and p.x<3 and p.y<0 and p.y> -15):return false
	if field.nearest(p,field.stream,false).x<margin:return false
	if field.nearest(p,field.trail,true).x<margin:return false
	for road in PLAN.ROADS:
		for j in range(1,road[2].size()):
			var a=road[2][j-1]
			var b=road[2][j]
			if Geometry2D.get_closest_point_to_segment(p,Vector2(a[0],a[1]),Vector2(b[0],b[1])).distance_to(p)<road[1]*.5+margin:return false
	for poly in plots:
		if Geometry2D.is_point_in_polygon(p,poly):return false
	return true

const PROPS=[preload("res://scenes/parts/prop_ceramic_jar.tscn"),preload("res://scenes/parts/prop_woven_basket.tscn"),preload("res://scenes/parts/barrel.tscn"),preload("res://scenes/parts/crate.tscn"),preload("res://scenes/parts/prop_grain_sack.tscn")]
var plots=[]
func detail():
	var grass=preload("res://scenes/parts/grass.tscn").instantiate()
	var tuft=grass.get_node("Visual").mesh
	grass.free()
	for id in PLAN.ROADS.size():
		var road=PLAN.ROADS[id]
		for j in range(1,road[2].size()):
			var a=road[2][j-1]
			var b=road[2][j]
			var start=Vector2(a[0],a[1])
			var end=Vector2(b[0],b[1])
			var dir=(end-start).normalized()
			var face=dir.orthogonal()
			for side in [-1,1]:
				var p=(start+end)*.5+face*side*(road[1]*.5+.53)
				if clear_space(p,.29) and clear_space(p+dir*1.3,.2) and clear_space(p-dir*1.3,.2):
					var base=Vector3(p.x,FIELD.street(p.x,p.y),p.y)
					var yaw=-dir.angle()
					if (id+j+side)%3!=0:
						if p.distance_to(Vector2(-7.25,2.))<3.:continue
						var h=1.7 if id%2 else 2.16
						block(base+Vector3.UP*(h*.5-.42),Vector3(3.2,h+.84,.32),"a18b71",yaw,true)
						block(base+Vector3.UP*h,Vector3(3.42,.17,.54),"343a3a",yaw)
						for s in [-1,1]:
							var post=base+Vector3(dir.x,0,dir.y)*s*1.5
							block(post+Vector3.UP*(h*.5-.4),Vector3(.23,h+1.,.39),"50483f",yaw)
					else:
						var prop=PROPS[rng.randi_range(0,PROPS.size()-1)].instantiate()
						add_child(prop)
						prop.position=base-Vector3.UP*.05
						prop.rotation.y=yaw
				for k in range(ceili(start.distance_to(end))):
					var pt=start+dir*k+face*side*(road[1]*.5+rng.randf_range(.13,.62))
					if not clear_space(pt,.07):continue
					for l in 3:
						var loc=pt+Vector2(rng.randf_range(-.41,.41),rng.randf_range(-.32,.32))
						stamp(tuft,Transform3D(Basis(Vector3.UP,rng.randf()*TAU),Vector3(loc.x,FIELD.street(loc.x,loc.y)-.08,loc.y)))
	var planted=[]
	for i in 290:
		var pt=Vector2(rng.randf_range(-39,34),rng.randf_range(-45,14))
		if not clear_space(pt,1.2) or planted.any(func(v):return pt.distance_to(v)<5.):continue
		if Geometry2D.get_closest_point_to_segment(pt,Vector2(63,-48),Vector2(3.98,-23.58)).distance_to(pt)<2.4:continue
		planted.append(pt)
		tree(Vector3(pt.x,FIELD.street(pt.x,pt.y)-.1,pt.y),[0,1,1,2,3][i%5],rng.randf_range(.82,1.37))
	# Give the old lantern a hook and shelter the clue crate.
	block(Vector3(-8.26,1.,-11.84),Vector3(.13,2.5,.13),"49342a")
	block(Vector3(-8.26,2.15,-11.53),Vector3(.13,.12,.75),"49342a")
	block(Vector3(-9.1,2.39,-11.55),Vector3(2.65,.22,1.46),"424443")
	block(Vector3(-10.14,1.,-11.84),Vector3(.13,2.7,.13),"49342a")
