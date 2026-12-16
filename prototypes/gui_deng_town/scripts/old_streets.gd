extends "res://scripts/landscape_builder.gd"
const STREET=preload("res://addons/procedural_paths/street.gd")
var homes := {}
var weather
var templates := {}
var variants={}
var foundation=BoxMesh.new()
var door_styles=[0,0,0]
var window_styles=[0,0,0,0]
var aged={}
var dye_wall=false
var fronts=[]
var projections=[]
var roof_forms=[0,0,0,0]
var grades=[0,0,0,0]
var landmarks={}
const SIGNS={15:"旧戏台",7:"沈氏祠",31:"义庄",5:"水磨坊"}
var wheel := Node3D.new()

func _ready():
	rng.seed=2183
	foundation.material=weather.material(2)
	# Swap the small paper stall with lot 30 so the original walk-in
	# workshop fits, with its door facing the lane behind the inn.
	var shop=preload("res://scenes/buildings/paper_workshop.tscn").instantiate()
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
	door.free()
	window.free()
	variants.clear()
	streets()
	var paving=preload("res://scripts/paving_contacts.gd").new($Paving.mesh)
	for i in fronts.size():
		var front=fronts[i]
		front.reserve(plots,i,projections)
		front.architecture()
		var house_node=homes[front.id]
		var rise=.18-front.floor_at(front.entrance,-.62,get_node("../../Valley"),paving).x
		var run=clampf(rise*1.6+.25,.6,2.)
		if front.id==46:run=2.57 # Long stair on the steep return lane.
		var ground=front.floor_at(front.entrance,-run,get_node("../../Valley"),paving).x
		house_node.approach(run,ground)
		front.footing(get_node("../../Valley"),paving,run,house_node.rise,self)
		front.remnants()
		collect_part(front.kit.finish(),front.frame,false)
		front.kit=null
	# Freeze the original scatter stream independently of paving tessellation.
	rng.state=785591846898219903
	detail()
	if blocks.has("a18b71"):blocks["a18b71"].material=plaster(true)
	mill()
	finish_parts()
	build_paper_light()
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

const ROOF=preload("res://scenes/parts/joinery/street_roof.gd")
var door=preload("res://scenes/parts/joinery/door.tscn").instantiate()
var window=preload("res://scenes/parts/joinery/window.tscn").instantiate()

func plaster(exposed:bool):
	return weather.street_plaster(exposed)

func house(b):
	var corners=[]
	for a in b.outline:corners.append(Vector2(a[0],a[1]))
	var c=(corners[0]+corners[2])*.5
	# Set the widened roof footprints back from the quay and adjoining eaves.
	var offsets={3:Vector2(-.96,0),17:Vector2(-.44,0),20:Vector2(.63,.91),
		24:Vector2(.64,0),32:Vector2(-.3,-.12),35:Vector2(0,-.31),36:Vector2(0,2.08),39:Vector2(1.35,0),
		43:Vector2(0,1.72)} # Clear the hand-built inn return wall.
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
	var h=maxf(FIELD.street(c.x,c.y),FIELD.street(c.x+toward.x*l*.46,c.y+toward.y*l*.46))
	# Sample the finished terrain under the walkable floor, including the
	# uphill wall. Never edit terrain data to fit a generated dwelling.
	var land=get_node("../../Valley")
	for i in 5:
		for j in 5:
			var point=c+(Vector2(i-2,j-2)*Vector2(w-1.04,l-1.04)*.25).rotated(-yaw)
			var y=PROFILE.ground(point,land)
			if is_finite(y):h=maxf(h,y-.13)
	var base=Vector3(c.x,h,c.y)
	var slot=((b.id-(3 if b.id>30 else 2))*17)%45
	var grade=0 if slot<9 else (1 if slot<27 else (2 if slot<41 else 3))
	grades[grade]+=1
	var basis=Basis(Vector3.UP,yaw)
	var tr=Transform3D(basis,base)
	var width=w-2*ROOF.OVERHANG
	var depth=l-2*ROOF.OVERHANG
	var floors=2 if kind==1 else 1
	var tall=floors*3.
	var key=Vector3(w,l,b.id)
	var form=ROOF.form_for(b.id,floors==2)
	roof_forms[form]+=1
	var roof=ROOF.build(w,l,grade,b.id,form)
	var front=preload("res://scenes/parts/joinery/frontage.gd").new(tr.translated_local(Vector3.FORWARD*depth*.5),width,b.id,grade,floors==2,SIGNS.has(b.id))
	fronts.append(front)
	aged[key]=roof.get_aabb()
	roof_triangles+=roof.surface_get_array_index_len(0)/3
	collect_part(roof,tr.translated_local(Vector3.UP*tall),true)
	stamp(foundation,tr.translated_local(Vector3.DOWN*1.45).scaled_local(Vector3(width+.19,3.14,depth+.19)))
	block(base+Vector3.UP*.085,Vector3(width+.24,.085,depth+.24),"666153",yaw)

	for x in [-1,1]:
		for z in [-1,1]:
			var post=tr*Vector3(x*(width*.5-.06),0,z*(depth*.5-.06))
			block(post+Vector3.UP*tall*.5,Vector3(.232,tall,.232),"572f23",yaw)
			block(post+Vector3.UP*.22,Vector3(.31,.36,.31),"72685a",yaw)
	for level in floors:
		for face in 4:
			var span=width if face%2==0 else depth
			var inset=depth if face%2==0 else width
			var frame=tr*Transform3D(Basis(Vector3.UP,face*PI*.5),Vector3.UP*level*3.)
			frame=frame.translated_local(Vector3.FORWARD*inset*.5)
			var openings=[]
			if face==0 and level==0:
				if SIGNS.has(b.id):
					openings=[[0.,door]]
				elif span>=5.15:
					openings=[[-span*.32,window],[0.,door],[span*.32,window]]
				else:
					openings=[[-span*.226,window],[span*.211,door]]
					if b.id==20:openings=[[-span*.211,door],[span*.226,window]]
			elif span>=4.1 and face%2==0:
				openings=[[-span*.23,window],[span*.23,window]]
			else:
				openings=[[0.,window]]
			if face==0 and level==0:
				for opening in openings:
					if opening[1]==door:front.entrance=opening[0]
					elif opening[0]<0:front.bay=opening[0]
			# Choose by facade, never by scatter order. Keep story signboards clear.
			var entry=door.Style.PANEL if kind==1 or b.id%3==2 else door.Style.PLAIN
			var sash=window.Style.DIAMOND if (b.id+face+level)%3==0 or kind==1 else window.Style.PAPER
			if grade>=2 and (b.id+face+level)%2==0:sash=window.Style.TORN
			if grade==3 or kind==2 and face!=0:sash=window.Style.SHUTTER
			if not SIGNS.has(b.id) and (grade==3 or b.id==3):entry=door.Style.SEALED
			wall(frame,span,openings,kind==1 or grade>=2,entry,sash,homes[b.id] if face==1 and level==0 and b.id!=3 else null,level==0 and b.id!=3)
			if face==0 and level==0:
				var home=preload("res://addons/building_interiors/house.gd").new()
				add_child(home)
				home.transform=frame
				var leaves=[]
				for signum in [-1,1]:
					var leaf_key=Vector2i(2+entry,signum)
					if not variants.has(leaf_key):
						door.style=entry
						variants[leaf_key]=door.piece(signum)
					leaves.append(variants[leaf_key])
				home.build(b.id,width,depth,front.entrance,leaves)
				homes[b.id]=home
			# The first house is approached from the back. Only intact windows
			# overlooking the route receive borrowed light.
			if b.id in [2,9,17,25,33] and face==2 and level==floors-1 and sash in [window.Style.DIAMOND,window.Style.PAPER]:
				pane_frames.append(frame.translated_local(Vector3(openings[0][0],1.55,.057)))
	if SIGNS.has(b.id):dress_front(b.id,base,basis,width,depth)
	if b.id%3==0 or b.id<7:
		var hook=tr*Vector3(-width*.36,2.76 if front.kind in [front.Type.HOME,front.Type.GALLERY] else 2.47,-depth*.5)
		block(hook-basis.z*.29,Vector3(.074,.088,.68),"482e21",yaw)
		facade_lamp(hook-basis.z*.53-Vector3.UP*.16,b.id,grade)

# Separate from the held lantern, the inn blackout and the bridge ritual.
enum Pool { GUIDE, OCCUPIED, EMBER }
var paper_light=MultiMeshInstance3D.new()
var pane_frames=[]
var lamp_meshes={}
var paper_glows={}
var lamp_groups=[0,0,0]

func build_paper_light():
	var pane=QuadMesh.new()
	pane.size=Vector2(1.071,1.104)
	var paper=ShaderMaterial.new()
	paper.shader=preload("res://scenes/parts/joinery/window_glow.gdshader")
	pane.material=paper
	var batch=MultiMesh.new()
	batch.mesh=pane
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.instance_count=pane_frames.size()
	for i in pane_frames.size():batch.set_instance_transform(i,pane_frames[i])
	paper_light.multimesh=batch
	paper_light.name="PaperLight"
	paper_light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paper_light.visible=false
	add_child(paper_light)

func facade_lamp(at,lot,grade):
	var role=Pool.OCCUPIED
	if lot in [2,6,15,24]:role=Pool.GUIDE
	elif grade>=2 or lot in [3,12,27]:role=Pool.EMBER
	lantern(at)
	var point=get_child(-1)
	var fixture=get_child(-2)
	var visual=fixture.get_node("Visual")
	lamp_groups[role]+=1
	if not lamp_meshes.has(role):
		var mesh=visual.mesh.duplicate()
		for i in mesh.get_surface_count():
			var surface=mesh.surface_get_material(i)
			if not surface.emission_enabled:continue
			var paper=surface.duplicate()
			paper.albedo_color=Color(["e7ab56","ce854e","996143"][role])
			paper.emission=Color(["ffb961","ff944c","f4693b"][role])
			mesh.surface_set_material(i,paper)
			paper_glows[role]=paper
		lamp_meshes[role]=mesh
	visual.mesh=lamp_meshes[role]
	fixture.set_meta("module_id","lane_lamp_%d"%role)
	point.set_meta("ambient_flame",true)
	point.set_meta("lane_pool",role)
	point.light_color=Color(["ffb36c","ff9c58","ef6c3b"][role])
	point.light_energy=[1.39,.74,.29][role]
	point.omni_range=[4.65,3.42,2.23][role]
	point.distance_fade_enabled=true
	point.distance_fade_begin=26. if role==Pool.GUIDE else 17.
	point.distance_fade_length=6.

# Each roof has a different span and broken-tile pattern. Bake rigid transforms
# into nearby meshes only. Keep timber one-sided and roof undersides visible.
const CELL_SIZE=22.
var panels={}
var roof_triangles=0
func collect_part(mesh,tr,is_roof):
	var cell=Vector3i(roundi(tr.origin.x/CELL_SIZE),int(is_roof),roundi(tr.origin.z/CELL_SIZE))
	if not panels.has(cell):
		var tool=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(mesh.surface_get_material(0))
		panels[cell]=tool
	panels[cell].append_from(mesh,0,tr)

func finish_parts():
	for cell in panels:
		var part=MeshInstance3D.new()
		part.name=("Roof" if cell.y else "Joinery")+"_%d_%d"%[cell.x,cell.z]
		part.mesh=panels[cell].commit()
		add_child(part)
	panels.clear()

func part_mesh(component,style):
	var key=Vector2i(int(component==door),style)
	if not variants.has(key):
		component.style=style
		variants[key]=component.mesh
	return variants[key]

func wall(frame,span,openings,exposed,entry,sash,room,interior):
	if not templates.has(exposed):
		var panel=BoxMesh.new()
		panel.material=plaster(exposed)
		templates[exposed]=panel
	var fill=func(x0,x1,y0,y1):
		if x1-x0<.001:return
		var center=Vector3((x0+x1)*.5,(y0+y1)*.5,.093)
		stamp(templates[exposed],frame.translated_local(center).scaled_local(Vector3(x1-x0,y1-y0,.186)))
	var edge=-span*.5
	for bay in openings:
		var x=bay[0]
		var component=bay[1]
		var w=component.W
		var y=.12 if component==door else .92
		fill.call(edge,x-w*.5,0.,3.)
		fill.call(x-w*.5,x+w*.5,0.,y)
		fill.call(x-w*.5,x+w*.5,y+component.H,3.)
		if component==door:door_styles[entry]+=1
		else:window_styles[sash]+=1
		var tr=frame.translated_local(Vector3(x,y,0))
		if room:
			var slot=Vector2i(9,sash)
			if not variants.has(slot):
				window.style=sash
				variants[slot]=window.piece(1)
				variants["casing"]=window.piece(2)
			collect_part(variants["casing"],tr,false)
			room.add_window(room.transform.affine_inverse()*tr,variants[slot])
		elif component==door:
			if not variants.has("jamb"):variants["jamb"]=door.piece(2)
			collect_part(variants["jamb"],tr,false)
		else:
			if interior:
				var key=Vector2i(10,sash)
				if not variants.has(key):
					window.style=sash
					variants[key]=window.piece(3)
				collect_part(variants[key],tr,false)
			else:collect_part(part_mesh(component,sash),tr,false)
		edge=x+w*.5
	fill.call(edge,span*.5,0.,3.)
	var yaw=frame.basis.get_euler().y
	block(frame*Vector3(0,2.83,0),Vector3(span+.13,.23,.29),"40291e",yaw)
	block(frame*Vector3(0,.07,0),Vector3(span,.134,.228),"503a2a",yaw)

func dress_front(id,base,basis,w,l):
	var yaw=basis.get_euler().y
	var front=base-basis.z*(l*.5+.12)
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
	# Keep the stage, tablets and boards beside the opening.
	front-=basis.x*(w*.5-.56)
	if id==15:
		block(front+Vector3.UP*1.25,Vector3(.81,2.2,.068),"271e1e",yaw)
		block(front+Vector3.UP*.25,Vector3(.85,.5,.55),"60422e",yaw)
		for j in 4:
			var seat=front+basis.x*(j%2-.5)*.39-basis.z*(.18+.44*(j/2))
			block(seat+Vector3.UP*.74,Vector3(.46,.48,.33),dark,yaw)
			block(seat+Vector3.UP*1.07+basis.z*.12,Vector3(.44,.49,.07),"583226",yaw)
	elif id==7:
		for j in 7:
			var p=front+basis.x*(j-3)*.106-basis.z*.15
			block(p+Vector3.UP*1.1,Vector3(.093,.49,.12),dark,yaw)
			block(p+Vector3.UP*1.1-basis.z*.067,Vector3(.046,.28,.017),"b99151",yaw)
		block(front+Vector3.UP*.82,Vector3(.84,.13,.51),dark,yaw)
	elif id==31:
		for y in [.88,1.4,1.92]:block(front+Vector3.UP*y,Vector3(.83,.21,.18),dark,yaw)

const PROFILE=preload("res://scripts/street_profile.gd")

func streets():
	var st=SurfaceTool.new()
	var verge=SurfaceTool.new()
	for surface in [st,verge]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
	var land=get_node("../../Valley")
	for idx in PLAN.ROADS.size():
		var route=PLAN.ROADS[idx]
		var pts=STREET.centreline(route[2],FIELD.street)
		var line=[]
		for i in pts.point_count:line.append(field.flat(pts.get_point_position(i)))
		if idx==1:
			var banks=FIELD.banks(line[0].y)
			pave(st,verge,[line[0],Vector2(banks.x,line[0].y)],route[1]*.5,idx,land)
			line[0]=Vector2(banks.y,line[0].y)
		pave(st,verge,line,route[1]*.5,idx,land)
	for surface in [st,verge]:
		surface.set_material(weather.material(4 if surface==st else 2))
		surface.generate_normals()
		surface.index()
		var model=MeshInstance3D.new()
		model.name="Paving" if surface==st else "RoadBed"
		model.mesh=surface.commit()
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

# Both segments share the same cross-section at a bend. The ribbons stop at
# the bridge abutments. The sloping apron also carries the character onto the pavement.
func pave(st,verge,line,half,idx,land):
	var offsets=[]
	var loop=line.front()==line.back()
	for i in line.size():
		var p=line[i]
		var prev=line[i-1] if i else (line[-2] if loop else p)
		var next=line[i+1] if i+1<line.size() else (line[1] if loop else p)
		var a=(p-prev).normalized().orthogonal()
		var b=(next-p).normalized().orthogonal()
		var m=(a+b).normalized()
		offsets.append(m/maxf(.62,m.dot(a if a!=Vector2.ZERO else b)))
	var cols=ceili(half*2/.36)
	var last=[]
	for i in range(1,line.size()):
		var steps=ceili(line[i-1].distance_to(line[i])/.37)
		for j in range(0 if i==1 else 1,steps+1):
			var t=float(j)/steps
			var p=line[i-1].lerp(line[i],t)
			var side=offsets[i-1].lerp(offsets[i],t)*PROFILE.width_at(p,half)
			# First east-bank run is only 1.2 m. A full 1.5 m miter folds
			# the inside corner back into the river. Taper that side at the quay.
			if idx==0 and i==1:
				side=Vector2(-1.8,0).lerp(side,smoothstep(0.,1.,t))
			var inner=side
			if idx==1 and line.size()>2 and i<=2:
				inner.x=1.05*t if i==1 else lerpf(1.05,side.x,t)
			var row=[]
			for k in range(-1,cols+2):
				var dir=signf(k-cols*.5)*side.normalized()
				var pt=p+(inner if k<cols*.5 else side)*clampf(2.*k/cols-1.,-1.,1.)
				var y=PROFILE.surface(pt,land)+idx*.002
				if idx==0 and i==1:y=lerpf(.043,y,smoothstep(0.,.23,t))
				if k<0 or k>cols:
					pt+=dir*.38
					y=minf(y-.11,PROFILE.ground(pt,land)-.026)
				row.append(Vector3(pt.x,y,pt.y))
				if last and row.size()>1:
					var target=verge if k==0 or k>cols else st
					target.set_color(Color("71685b") if target==verge else Color("f5f5f5"))
					for v in [last[k],last[k+1],row[k],last[k+1],row[k+1],row[k]]:
						target.add_vertex(v)
			last=row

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
# Test the full courtyard wall segment against each door landing.
func blocks_approach(p:Vector2,dir:Vector2)->bool:
	for h in homes.values():
		var start=h.to_global(Vector3(h.entry,0,-.24))
		var end=h.to_global(Vector3(h.entry,0,-h.approach_length-.55))
		if dir==Vector2.ZERO:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(start.x,start.z),Vector2(end.x,end.z)))<1.04:return true
			continue
		var points=Geometry2D.get_closest_points_between_segments(p-dir*1.6,p+dir*1.6,Vector2(start.x,start.z),Vector2(end.x,end.z))
		if points[0].distance_to(points[1])<.82:return true
	return false

var plots=[]
func detail():
	var land=get_node("../../Valley")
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
						var dye:bool=p.distance_to(Vector2(16.03,-19.75))<.2
						if not dye and blocks_approach(p,dir):continue
						if dye:base.z+=.94
						block(base+Vector3.UP*(h*.5-.42),Vector3(1.46 if dye else 3.2,h+.84,.32),"a18b71",yaw,true)
						block(base+Vector3.UP*h,Vector3(1.65 if dye else 3.42,.17,.54),"343a3a",yaw)
						# Indigo bolts hang over the generated dyeworks courtyard wall.
						if dye:
							var cloth=preload("res://scenes/parts/joinery/timber.gd").new()
							var fabric=preload("res://scenes/parts/joinery/frontage.gd")
							for k in 3:
								var x=(k-1)*.45
								cloth.box(Vector3(x,h+.107,0),Vector3(.54,.03,.618),"475365")
								fabric.rag(cloth,Vector3(x,h+.118,-.308),.54,1.33-.28*k,k!=1)
							collect_part(cloth.finish(),Transform3D(Basis(Vector3.UP,PI*.5),base),false)
							dye_wall=true
						for s in [-1,1]:
							var post=base+Vector3(dir.x,0,dir.y)*s*(.65 if dye else 1.5)
							block(post+Vector3.UP*(h*.5-.4),Vector3(.23,h+1.,.39),"50483f",yaw)
					else:
						var asset=PROPS[rng.randi_range(0,PROPS.size()-1)]
						if not blocks_approach(p,Vector2.ZERO):
							var prop=asset.instantiate()
							add_child(prop)
							prop.position=base-Vector3.UP*.05
							prop.rotation.y=yaw
				for k in range(ceili(start.distance_to(end))):
					var pt=start+dir*k+face*side*(road[1]*.5+rng.randf_range(.13,.62))
					if not clear_space(pt,.07):continue
					for l in 3:
						var loc=preload("res://addons/procedural_scatter/placement.gd").jitter(rng,pt,Vector2(.41,.32))
						stamp(tuft,Transform3D(Basis(Vector3.UP,rng.randf()*TAU),Vector3(loc.x,PROFILE.ground(loc,land)-.012,loc.y)),12.)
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
		# Reserve the canopy as well as the trunk. Consume both random draws
		# even for rejected trees so unaffected neighbours keep their seeds.
		var scale_factor=rng.randf_range(.82,1.37)
		var clearance=4.
		for poly in plots:
			for edge in 4:
				clearance=minf(clearance,pt.distance_to(Geometry2D.get_closest_point_to_segment(pt,poly[edge],poly[(edge+1)%4])))
		if clearance<.95:
			rng.randi()
			continue
		var sapling=tree(Vector3(pt.x,FIELD.street(pt.x,pt.y)-.1,pt.y),[0,1,1,2,3][i%5],scale_factor)
		var bounds=sapling.mesh.get_aabb()
		var radius=maxf(Vector2(bounds.size.x,bounds.size.z).length()*.5,.1)
		var breadth=minf(scale_factor,(clearance+.16)/radius)
		sapling.scale=Vector3(breadth,scale_factor,breadth)
	# Give the old lantern a hook and shelter the clue crate.
	block(Vector3(-8.26,1.,-11.84),Vector3(.13,2.5,.13),"49342a")
	block(Vector3(-8.26,2.15,-11.53),Vector3(.13,.12,.75),"49342a")
	block(Vector3(-9.1,2.39,-11.55),Vector3(2.65,.22,1.46),"424443")
	block(Vector3(-10.14,1.,-11.84),Vector3(.13,2.7,.13),"49342a")
