extends "res://scripts/landscape_builder.gd"
const STREET=preload("res://addons/procedural_paths/street.gd")
var weather
var templates := {}
var aged={}
var grades=[0,0,0,0]
var landmarks={}
const SIGNS={15:"旧戏台",7:"沈氏祠",31:"义庄",5:"水磨坊"}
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
	merge_frame(shop)
	merge_frame(shelter)
	for building in PLAN.BUILDINGS:
		if building.id not in [1,30]: house(building)
	streets()
	detail()
	if blocks.has("a18b71"):blocks["a18b71"].material=plaster(true)
	mill()
	finish()

# These two walk-in sets use fixed, plain timber boxes. Retain collision and all props.
func merge_frame(building:Node3D):
	var parts=[]
	var sources=[]
	for node in building.find_children("*","MeshInstance3D",true,false):
		if not node.mesh is BoxMesh or not node.visible or node.material_override or node.get_surface_override_material(0):continue
		var mat=node.mesh.material
		if not mat is StandardMaterial3D or mat.albedo_texture or mat.transparency or mat.emission_enabled or mat.vertex_color_use_as_albedo:continue
		if not is_equal_approx(mat.roughness,.91) or mat.metallic:continue
		parts.append([node.mesh,building.global_transform.affine_inverse()*node.global_transform])
		sources.append(node)
	if parts.size()<2:return
	var frame=MeshInstance3D.new()
	frame.name="StaticFrame"
	frame.mesh=preload("res://addons/environment_materials/weather.gd").simplify(parts,parts[0][0].material)[0][0]
	building.add_child(frame)
	for node in sources:node.hide()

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
		var surface=mesh.mesh
		if surface is BoxMesh and surface.size.x>3.8 and surface.size.y>2.4:
			surface=surface.duplicate()
			surface.material=plaster(kind==1)
		parts.append([surface,tr])
	templates[kind]=[bounds,preload("res://addons/environment_materials/weather.gd").simplify(parts)]
	house_root.free()
	return templates[kind]

func plaster(exposed:bool):
	return weather.street_plaster(exposed)

func house(b):
	var corners=[]
	for a in b.outline:corners.append(Vector2(a[0],a[1]))
	var c=(corners[0]+corners[2])*.5
	# Set the widened roof footprints back from the quay and adjoining eaves.
	var offsets={3:Vector2(-.96,0),17:Vector2(-.44,0),20:Vector2(.63,0),
		24:Vector2(.64,0),32:Vector2(-.3,-.12),35:Vector2(0,-.31),39:Vector2(1.35,0)}
	c+=offsets.get(b.id,Vector2.ZERO)
	var axis=corners[1]-corners[0]
	var w=axis.length()
	var l=corners[2].distance_to(corners[1])
	var yaw=-axis.angle()
	var near=Vector2(999,999)
	for route in PLAN.ROADS:
		for j in range(1,route[2].size()):
			var a=route[2][j-1]
			var z=route[2][j]
			var q=Geometry2D.get_closest_point_to_segment(c,Vector2(a[0],a[1]),Vector2(z[0],z[1]))
			if c.distance_to(q)<c.distance_to(near):near=q
	# Shuttered facades face local -Z. Choose the street-facing side first.
	var toward=(near-c).normalized()
	if absf(toward.dot(axis.normalized()))>.707:
		yaw+=PI*.5
		var swap=w
		w=l
		l=swap
	if Vector2(-sin(yaw),-cos(yaw)).dot(toward)<0:yaw+=PI
	# Small plots take a one-bay facade, never a squeezed multi-bay shop.
	var kind=1 if b.id==2 or b.id%4==1 else 0
	if w>=5.7 and l>=4.7:kind=2
	w=maxf(4.46,w*1.12)
	l=maxf(3.82,l*1.1)
	corners.clear()
	for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		corners.append(c+(v*Vector2(w,l)*.5).rotated(-yaw))
	plots.append(PackedVector2Array(corners))
	var part=template(kind)
	var limits:AABB=part[0]
	var h=FIELD.street(c.x,c.y)
	h=maxf(h,FIELD.street(c.x+toward.x*l*.46,c.y+toward.y*l*.46))
	var base=Vector3(c.x,h,c.y)
	var factor=Vector3(w/limits.size.x,1.22 if kind<2 else 1.12,l/limits.size.z)
	var tr=Transform3D(Basis(Vector3.UP,yaw).scaled_local(factor),base)
	tr.origin-=tr.basis*Vector3(limits.get_center().x,limits.position.y,limits.get_center().z)
	var slot=((b.id-(3 if b.id>30 else 2))*17)%45
	var grade=0 if slot<9 else (1 if slot<27 else (2 if slot<41 else 3))
	grades[grade]+=1
	for m in part[1]:
		var mesh=m[0]
		if mesh is ArrayMesh and m[1]==Transform3D.IDENTITY and mesh.get_surface_count()==1:
			var key=Vector2i(kind,grade)
			if not aged.has(key):
				aged[key]=preload("res://addons/procedural_buildings/weathered_roof.gd").deform(mesh,limits,grade)
			mesh=aged[key]
		stamp(mesh,tr*m[1],12. if mesh is ArrayMesh else 24.)
	var orientation=Basis(Vector3.UP,yaw)
	if kind<2:
		var eave=base+orientation*Vector3(0,2.93 if kind==0 else 5.92,-l*.46)
		for k in 11:
			if grade>1 and k in [7,8]:continue
			block(eave+orientation.x*(k-5)*w*.085,Vector3(.086,.11,.49),"483629",yaw)
		if grade>=2:
			var end=eave+orientation.x*w*.22
			stamp(blocks["483629"],Transform3D(orientation*Basis(Vector3.RIGHT,-.57),end).scaled_local(Vector3(.11,.12,.82)))
	if SIGNS.has(b.id):dress_front(b.id,base,orientation,w,l)
	if kind<2:
		# Side windows keep a human scale even on the long walls of corner houses.
		for signum in [-1,1]:
			var face=base+tr.basis*Vector3(signum*1.98,1.48,0)
			var along=Basis(Vector3.UP,yaw).z
			block(face,Vector3(.08,.86,1.25),"352d28",yaw)
			for j in 8:
				block(face+along*(j-3.5)*.16,Vector3(.14,.86,.046),"72553b",yaw)
			for j in [-1,1]:
				block(face+Vector3.UP*.44*j,Vector3(.21,.1,1.47),"543c2f",yaw)
	var tall=limits.size.y*factor.y*.8
	block(base-Vector3.UP*1.55,Vector3(w*.92,3.2,l*.92),"514e46",yaw)
	collider(base+Vector3.UP*(tall-3)*.5,Vector3(.87*w,tall+3,.87*l),yaw)
	if b.id%3==0 or b.id<7:
		var p=base+Basis(Vector3.UP,yaw)*Vector3(w*.27,2.59,-l*.5-.1)
		lantern(p)

func dress_front(id,base,basis,w,l):
	var yaw=basis.get_euler().y
	var front=base-basis.z*(l*.5+.1)
	var dark="382e27"
	var fabric="71312a" if id==15 else "ada381"
	var marker=Label3D.new()
	marker.name="Sign%d"%id
	marker.text=SIGNS[id]
	marker.font_size=88
	marker.pixel_size=.0039
	marker.outline_size=0
	marker.shaded=true
	marker.modulate=Color("d0b17d")
	add_child(marker)
	marker.position=front+Vector3.UP*2.59-basis.z*.096
	marker.rotation.y=yaw+PI
	landmarks[id]=marker
	block(front+Vector3.UP*2.59,Vector3(2.21,.58,.18),dark,yaw)
	for side in [-1,1]:
		var post=front+basis.x*side*w*.31
		block(post+Vector3.UP*1.43,Vector3(.17,2.86,.19),dark,yaw)
		block(post+Vector3.UP*.12,Vector3(.33,.37,.34),"686453",yaw)
		if id==5:continue
		for k in (5 if id==15 else 2):
			var h=1.77+.17*sin(k+side)
			var loc=post-basis.x*side*k*.118-basis.z*(.13+.033*(k%2))
			block(loc+Vector3.UP*(2.32-h*.5),Vector3(.13,h,.049),fabric,yaw)
	if id==15:
		block(front+Vector3.UP*1.25,Vector3(w*.62,2.2,.068),"271e1e",yaw)
		block(front+Vector3.UP*.25,Vector3(w*.79,.5,.81),"60422e",yaw)
		for j in 4:
			var seat=front+basis.x*(j-1.5)*.63-basis.z*.18
			block(seat+Vector3.UP*.74,Vector3(.46,.48,.33),dark,yaw)
			block(seat+Vector3.UP*1.07+basis.z*.12,Vector3(.44,.49,.07),"583226",yaw)
	elif id==7:
		for j in 7:
			var p=front+basis.x*(j-3)*.24-basis.z*.15
			block(p+Vector3.UP*1.1,Vector3(.18,.49,.12),dark,yaw)
			block(p+Vector3.UP*1.1-basis.z*.067,Vector3(.046,.28,.017),"b99151",yaw)
		block(front+Vector3.UP*.82,Vector3(2.,.13,.51),dark,yaw)
	elif id==31:
		for y in [.88,1.4,1.92]:block(front+Vector3.UP*y,Vector3(2.2,.21,.18),dark,yaw)

func streets():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for idx in PLAN.ROADS.size():
		var route=PLAN.ROADS[idx]
		var pts=STREET.centreline(route[2],FIELD.street)
		var half=route[1]*.5
		for i in range(1,pts.point_count):
			var a=field.flat(pts.get_point_position(i-1))
			var b=field.flat(pts.get_point_position(i))
			var dir=(b-a).normalized()
			if idx==1 and i==1:
				pave(st,a,Vector2(FIELD.banks(a.y).x,a.y),half,idx)
				pave(st,Vector2(FIELD.banks(b.y).y,b.y),b,half,idx)
			else:
				pave(st,a-dir*.46,b+dir*.46,half,idx)
	st.set_material(weather.material(4))
	st.generate_normals()
	var model=MeshInstance3D.new()
	model.mesh=st.commit()
	add_child(model)
	model.set_meta("module_id","street")
	model.create_trimesh_collision()
	# Quay, mooring posts and ferry landing.
	for bank in 2:
		for z in range(-48,14):
			if z in range(-24,-20) or (bank==1 and (z>-34 and z< -26 or z>7)):continue
			var x0=FIELD.banks(z-.5)[bank]
			var x1=FIELD.banks(z+.5)[bank]
			var x=(x0+x1)*.5
			var angle=atan(x1-x0)
			var length=Vector2(1,x1-x0).length()+.03
			block(Vector3(x,-.57,z),Vector3(.48,1.24,length),"615f54",angle)
			if z%3==0 or z in [-25,-20,-34,-26,7,13]:
				block(Vector3(x,.44,z),Vector3(.21,1.,.21),"47382c")
			block(Vector3(x,.79,z),Vector3(.13,.13,length),"523d2e",angle)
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
		var left=side*STREET.width_at(p,half)
		var right=side*STREET.width_at(q,half)
		for k in cols:
			var u=2.*k/cols-1
			var v=2.*(k+1)/cols-1
			var tint=Color.WHITE.darkened(rng.randf_range(.01,.07))
			st.set_color(tint)
			for pt in [p+left*u,p+left*v,q+right*u,p+left*v,q+right*v,q+right*u]:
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
	if p.distance_to(Vector2(-3.75,7.45))<3.45 or (p.x>-3 and p.x<3.1 and p.y>9.):return false
	if (p.x>FIELD.banks(p.y).x-.4 and p.x<FIELD.banks(p.y).y+.4) or (p.x>-12 and p.x<3 and p.y<0 and p.y> -15):return false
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
	var tuft=preload("res://addons/environment_materials/weather.gd").compact_kit(grass.get_node("Visual").mesh)
	grass.free()
	tuft.surface_set_material(0,wind.material("grass"))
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
						if p.distance_to(Vector2(-25.8,-24.3))<3.4:continue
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
						stamp(tuft,Transform3D(Basis(Vector3.UP,rng.randf()*TAU),Vector3(loc.x,FIELD.street(loc.x,loc.y)-.08,loc.y)),12.)
	var planted=[]
	for i in 290:
		var pt=Vector2(rng.randf_range(-39,34),rng.randf_range(-45,14))
		if pt.distance_to(Vector2(-3.75,7.45))<4.:continue
		if not clear_space(pt,1.2) or planted.any(func(v):return pt.distance_to(v)<5.):continue
		if Geometry2D.get_closest_point_to_segment(pt,Vector2(63,-48),Vector2(3.98,-23.58)).distance_to(pt)<2.4:continue
		planted.append(pt)
		if pt.distance_to(Vector2(-25.7,-24.8))<2.55:
			rng.randf()
			rng.randi()
			continue
		tree(Vector3(pt.x,FIELD.street(pt.x,pt.y)-.1,pt.y),[0,1,1,2,3][i%5],rng.randf_range(.82,1.37))
	# Give the old lantern a hook and shelter the clue crate.
	block(Vector3(-8.26,1.,-11.84),Vector3(.13,2.5,.13),"49342a")
	block(Vector3(-8.26,2.15,-11.53),Vector3(.13,.12,.75),"49342a")
	block(Vector3(-9.1,2.39,-11.55),Vector3(2.65,.22,1.46),"424443")
	block(Vector3(-10.14,1.,-11.84),Vector3(.13,2.7,.13),"49342a")
