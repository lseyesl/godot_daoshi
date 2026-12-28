extends "res://scripts/landscape_builder.gd"
const STREET=preload("res://addons/procedural_paths/street.gd")
var homes := {}
var baked:Dictionary={}
var approaches:Dictionary={}
var roof_recipes:Array=[]
var compact:=false
const Archive=preload("street_archive.gd")
var weather
var templates := {}
var variants={}
var foundation=BoxMesh.new()
var door_styles=[0,0,0,0,0,0]
var window_styles=[0,0,0,0,0,0,0]
var aged={}
var roadside:Dictionary={}
var fronts=[]
# Side, goods. Stalls use the blank bay between the corner post and side sash.
const STALLS={33:[-1,"pottery"],29:[1,"lanterns"],25:[1,"herbs"],50:[1,"tea"],8:[-1,"pottery"]}
var stall_frames:Dictionary={}
var projections=[]
var roof_forms=[0,0,0,0]
var grades=[0,0,0,0]
var landmarks={}
const Footprint=preload("res://scenes/interiors/footprint.gd")
const SIGNS=Footprint.SIGNS
var wheel := Node3D.new()

func _ready():
	rng.seed=2183
	var args=OS.get_cmdline_user_args()
	compact="--xr-sim" in args or "--pcvr" in args
	if not get_parent().get_parent().has_meta("bake_static"):
		baked=Archive.read(get_node("../../Valley").terrain!=null,compact)
	if baked:
		aged=baked.aged
		roof_triangles=baked.xr_triangles if compact else baked.triangles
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
	# Reuse the town's weather-driven wall and stone materials without editing the kit.
	var floorboards=StandardMaterial3D.new()
	floorboards.albedo_texture=preload("res://addons/material_library/textures/rough_wood.jpg")
	floorboards.albedo_color=Color("ac9276")
	floorboards.roughness=.84
	floorboards.uv1_triplanar=true
	floorboards.uv1_world_triplanar=true
	floorboards.uv1_scale=Vector3(.64,.64,.64)
	for panel in shop.get_children():
		if not panel is MeshInstance3D or not panel.mesh is BoxMesh:continue
		var size:Vector3=panel.mesh.size
		if size.y>1.2 and maxf(size.x,size.z)>1.5:
			panel.material_override=plaster(true)
		elif size.y<.6 and maxf(size.x,size.z)>3.9:
			panel.material_override=weather.material(2) if size.y>.36 else floorboards
	for side in [-1,1]:
		var rack=shop.position+Vector3(side*1.66,0,2.26)
		for i in 9:
			block(rack+Vector3((i-4)*.11,.57,.01),Vector3(.028,1.08,.035),"967044")
		for y in [.24,.96]:block(rack+Vector3(0,y,.04),Vector3(1.06,.045,.045),"613f2c")
	for x in [-2.19,-.78,.78,2.19]:
		block(shop.position+Vector3(x,1.28,-2.16),Vector3(.13,2.49,.17),"4f3022")
	merge_frame(shop)
	merge_frame(shelter)
	for building in PLAN.BUILDINGS:
		if building.id not in [1,30]: house(building)
	door.free()
	window.free()
	variants.clear()
	streets()
	var paving=null if baked else preload("res://scripts/paving_contacts.gd").new($Paving.mesh)
	for i in fronts.size():
		var front=fronts[i]
		front.reserve(plots,i,projections)
		if not baked:front.architecture()
		var house_node=homes[front.id]
		if front.id==15:
			preload("res://scenes/parts/joinery/opera_stage.gd").new().build(self,house_node)
			front.kit=null
			continue
		if baked:
			var row=baked.approaches[front.id]
			house_node.approach(row.run,row.ground)
			front.drain_runs=row.drains
			front.shards=row.shards
			front.steps=row.steps
			front.traces=row.traces
			front.foundation_blocks(self)
		else:
			var rise=.18-front.floor_at(front.entrance,-.62,get_node("../../Valley"),paving).x
			var run=clampf(rise*1.6+.25,.6,2.)
			# The coarse valley triangles dip below the sampled mill threshold.
			# Land the ramp on the flat approach beyond the first triangle.
			if front.id==5 and not get_node("../../Valley").terrain:run=1.75
			if front.id==41:run=2.45
			if front.id==42:run=2.43 # Span the downhill verge to the paved end of South Lane.
			if front.id==46:run=2.57 # Long stair on the steep return lane.
			var ground=front.floor_at(front.entrance,-run,get_node("../../Valley"),paving).x
			house_node.approach(run,ground)
			front.footing(get_node("../../Valley"),paving,run,house_node.rise,self)
			approaches[front.id]={"run":run,"ground":ground,"drains":front.drain_runs,
				"shards":front.shards,"steps":front.steps,"traces":front.traces}
		if front.id in [16,32]:front.shop_board(self,"药材铺" if front.id==16 else "戏衣铺")
		if not baked:
			front.remnants()
			collect_part(front.kit.finish(),front.frame,false)
		front.kit=null
	# Freeze the original scatter stream independently of paving tessellation.
	rng.state=785591846898219903
	detail()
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

func add_roof(w,l,grade,id,form,frame)->AABB:
	var roof=ROOF.build(w,l,grade,id,form,false,compact)
	roof_triangles+=roof.surface_get_array_index_len(0)/3
	collect_part(roof,frame,true)
	collect_part(ROOF.build(w,l,grade,id,form,true),frame,true,true)
	if get_parent().get_parent().has_meta("bake_static"):
		roof_recipes.append([w,l,grade,id,form,frame])
	return roof.get_aabb()

func house(b):
	var layout=Footprint.layout(b)
	var c=layout.center
	var w=layout.w
	var l=layout.l
	var yaw=layout.yaw
	var toward=layout.toward
	var kind=layout.kind
	var corners=[]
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
	# East terrace has a second hillside collision above the terrain grid.
	h=maxf(h,b.get("min_base",-INF))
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
	var front=preload("res://scenes/parts/joinery/frontage.gd").new(tr.translated_local(Vector3.FORWARD*depth*.5),width,b.id,grade,floors==2,SIGNS.has(b.id))
	fronts.append(front)
	if not baked:
		var roof_frame=tr.translated_local(Vector3.UP*tall)
		attic(roof_frame,width,depth,form)
		aged[key]=add_roof(w,l,grade,b.id,form,roof_frame)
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
				var x=Footprint.entrance(b.id,span,floors==2)
				if SIGNS.has(b.id):
					openings=[[x,door]]
				elif floors==2:
					openings=[[-span*.282,window],[x,door]]
				elif x==0.:
					openings=[[-span*.32,window],[x,door],[span*.32,window]]
				elif x<0.:
					openings=[[x,door],[span*.226,window]]
				else:
					openings=[[-span*.226,window],[x,door]]
			elif level==0 and b.id in SHEDS and face==(1 if SHEDS[b.id][0]<0 else 3):
				# The lean-to occupies the front end of the side wall.
				# Keep the full window (including the opening sash) past its roof.
				openings=[[SHEDS[b.id][0]*maxf(0.,3.12-span*.5),window]]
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
			if entry!=door.Style.SEALED:
				if b.id in [7,15,21,31,33]:entry=door.Style.STUDDED
				elif front.kind==front.Type.SHOP or b.id in [9,37]:entry=door.Style.LATTICE
				elif b.id in [5,12,16,19,25,28,41]:entry=door.Style.BRACED
			if face==0 or level>0:
				if entry==door.Style.LATTICE:sash=window.Style.SCREEN
				elif entry==door.Style.STUDDED or b.id in [2,10,22,29,45]:sash=window.Style.MOON
				elif entry==door.Style.BRACED:sash=window.Style.SLATS
			wall(frame,span,openings,kind==1 or grade>=2,entry,sash,homes[b.id] if face==1 and level==0 and b.id!=3 else null,b.id!=3,level==0)
			if level==0 and b.id in STALLS and face==(1 if STALLS[b.id][0]<0 else 3):
				var anchor=frame.translated_local(Vector3.RIGHT*STALLS[b.id][0]*(1.4-span*.5))
				if not baked:
					var stall=preload("res://scenes/parts/joinery/frontage.gd").new(anchor,2.1,b.id,grade,false,false)
					stall.stall(STALLS[b.id][1])
					collect_part(stall.kit.finish(),anchor,false)
				stall_frames[b.id]=anchor
				collider(anchor*Vector3(0,.78,-.31),Vector3(1.96,.28,.61),anchor.basis.get_euler().y)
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
				home.set_meta("wear_grade",grade)
				var loft_timber=preload("res://scenes/parts/joinery/timber.gd").new() if floors==2 else null
				home.build(b.id,width,depth,front.entrance,leaves,b.id==3,loft_timber,door.STRETCH)
				homes[b.id]=home
			# Interior finishes use the same openings as the shell, including custom entries.
			if preload("res://scenes/interiors/room_lining.gd").supports(b.id):
				var host=homes[b.id]
				if not host.has_meta("room_faces"):host.set_meta("room_faces",[])
				var bays=[]
				for opening in openings:
					bays.append([opening[0],opening[1]==door,opening[1].W,opening[1].H])
				host.get_meta("room_faces").append([host.transform.affine_inverse()*frame,span,bays,face==1 and level==0])
			# The first house is approached from the back. Only intact windows
			# overlooking the route receive borrowed light.
			if b.id in [2,9,17,25,33] and face==2 and level==floors-1 and sash in [window.Style.DIAMOND,window.Style.PAPER,window.Style.MOON,window.Style.SCREEN]:
				pane_frames.append(frame.translated_local(Vector3(openings[0][0],1.55,.057)))
	if b.id!=15 and SIGNS.has(b.id):dress_front(b.id,base,basis,width,depth)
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
		lamp_meshes[role]=compact_lantern(mesh)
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
	return point

# Each roof has a different span and broken-tile pattern. Bake rigid transforms
# into nearby meshes only. Keep timber one-sided and roof undersides visible.
# Smaller than the long street blocks so a visible eave doesn't keep an
# entire block of hidden windows in the draw list.
const CELL_SIZE=15.
var panels={}
var roof_triangles=0
func collect_part(mesh,tr,is_roof,distant=false,proxy=null):
	if baked:return
	if not is_roof and not distant:
		collect_part(proxy if proxy else mesh,tr,false,true)
	var cell=Vector3i(roundi(tr.origin.x/CELL_SIZE),int(is_roof)+2*int(distant),roundi(tr.origin.z/CELL_SIZE))
	if not panels.has(cell):
		var tool=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(mesh.surface_get_material(0))
		panels[cell]=tool
	panels[cell].append_from(mesh,0,tr)

var wall_vertices:=PackedVector3Array()
var wall_indices:=PackedInt32Array()

# All coordinates are local to the quarter. Feed the engine depth rasterizer,
# never change the visibility of an entire house on a single ray hit.
func blocker_quad(frame,a,b,c,d):
	var start=wall_vertices.size()
	for v in [a,b,c,d]:wall_vertices.append(frame*v)
	for j in [0,1,2,0,2,3]:wall_indices.append(start+j)

func attic(frame,width,depth,form):
	# The roof's lower envelope is (1-t)(1-.33t). Two inset segments
	# lie inside both tessellations, omitting curled eaves and ornaments.
	var run=depth*.5+ROOF.OVERHANG-.055
	var height=ROOF.ridge_height(run,form)
	var half=Vector3.RIGHT*(width*.5-.08)
	for side in [-1,1]:
		var a=Vector3.UP*(height*.965)
		var b=Vector3(0,height*.39,side*run*.5)
		var c=Vector3(0,0,side*(depth*.5-.08))
		for line in [[a,b],[b,c]]:
			blocker_quad(frame,line[0]-half,line[0]+half,line[1]+half,line[1]-half)
		for edge in [half,-half]:
			blocker_quad(frame,edge,edge+a,edge+b,edge+c)

func wall_depth(frame,x0,x1,y0,y1):
	if baked:return
	blocker_quad(frame,Vector3(x0,y0,.06),Vector3(x1,y0,.06),
		Vector3(x1,y1,.06),Vector3(x0,y1,.06))

func finish_parts():
	if baked:
		Archive.mount(self,compact)
		return
	if not wall_indices.is_empty():
		var walls=ArrayOccluder3D.new()
		walls.set_arrays(wall_vertices,wall_indices)
		var blocker=OccluderInstance3D.new()
		blocker.name="SolidWalls"
		blocker.occluder=walls
		add_child(blocker)
		wall_vertices=PackedVector3Array()
		wall_indices=PackedInt32Array()
	for cell in panels:
		if cell.y>=2:continue
		var part=MeshInstance3D.new()
		part.name=("Roof" if cell.y else "Joinery")+"_%d_%d"%[cell.x,cell.z]
		part.mesh=panels[cell].commit()
		var proxy=panels[Vector3i(cell.x,cell.y+2,cell.z)].commit()
		# One conservative envelope for occlusion, range tests and both LODs.
		# A mesh swap must not move the culling bounds past the corner of a house.
		part.custom_aabb=part.mesh.get_aabb().merge(proxy.get_aabb())
		part.set_meta("full_tiles",part.mesh)
		part.set_meta("distant_tiles",proxy)
		if cell.y==1:
			add_shadow(part,proxy)
		add_child(part)
	panels.clear()

func add_shadow(part:MeshInstance3D,proxy:Mesh):
	# Tile ribs need not enter either directional shadow cascade.
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var caster=MeshInstance3D.new()
	caster.name="EavesShadow"
	caster.mesh=proxy
	caster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	part.add_child(caster)

func part_mesh(component,style):
	var key=Vector2i(int(component==door),style)
	if not variants.has(key):
		component.style=style
		variants[key]=component.mesh
	return variants[key]

func wall(frame,span,openings,exposed,entry,sash,room,interior,ground_floor):
	if not templates.has(exposed):
		var panel=BoxMesh.new()
		panel.material=plaster(exposed)
		templates[exposed]=panel
	var fill=func(x0,x1,y0,y1):
		if x1-x0<.001:return
		var center=Vector3((x0+x1)*.5,(y0+y1)*.5,.06)
		stamp(templates[exposed],frame.translated_local(center).scaled_local(Vector3(x1-x0,y1-y0,.12)))
	# One continuous depth surface across opaque fixed panes and posts.
	# Leave the full opening of doors, hinged sashes, shutters and torn paper clear.
	# Extend the same depth strips into the foundation. Each ground-floor
	# wall saves a quad without sealing a single door or movable window.
	var bottom := -2.94 if ground_floor else 0.
	var start=-span*.5+.06
	var edge=-span*.5
	for bay in openings:
		var x=bay[0]
		var component=bay[1]
		var w=component.W
		var y=.12 if component==door else .92
		if component==door or room or sash in [window.Style.TORN,window.Style.SHUTTER]:
			wall_depth(frame,start,x-w*.5,bottom,3.)
			wall_depth(frame,x-w*.5,x+w*.5,bottom,y)
			wall_depth(frame,x-w*.5,x+w*.5,y+component.H,3.)
			start=x+w*.5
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
				if not baked:variants["casing"]=window.piece(2)
			if not baked:collect_part(variants["casing"],tr,false)
			room.add_window(room.transform.affine_inverse()*tr,variants[slot])
		elif baked:
			pass # Fixed sashes and jambs already belong to the street cells.
		elif component==door:
			if not variants.has("jamb"):
				variants["jamb"]=door.piece(2)
				variants["far_jamb"]=door.piece(2,true)
			collect_part(variants["jamb"],tr,false,false,variants["far_jamb"])
		else:
			var far_key=Vector2i(11,sash)
			if not variants.has(far_key):variants[far_key]=window.distant(sash)
			if interior:
				var key=Vector2i(10,sash)
				if not variants.has(key):
					window.style=sash
					variants[key]=window.piece(3)
				collect_part(variants[key],tr,false,false,variants[far_key])
			else:collect_part(part_mesh(component,sash),tr,false,false,variants[far_key])
		edge=x+w*.5
	wall_depth(frame,start,span*.5-.06,bottom,3.)
	fill.call(edge,span*.5,0.,3.)
	var yaw=frame.basis.get_euler().y
	block(frame*Vector3(0,2.83,0),Vector3(span+.13,.23,.29),"40291e",yaw)
	block(frame*Vector3(0,.07,0),Vector3(span,.134,.228),"503a2a",yaw)

func dress_front(id,base,basis,w,l):
	var yaw=basis.get_euler().y
	var front=base-basis.z*(l*.5+.12)
	var dark="382e27"
	landmark_trim(id,front,basis,w)
	var fabric="ada381"
	var marker=Label3D.new()
	marker.name="Sign%d"%id
	marker.text=SIGNS[id]
	marker.font_size=88
	marker.pixel_size=.0039
	marker.outline_size=0
	marker.shaded=true
	marker.modulate=Color("d0b17d")
	add_child(marker)
	# Seat the tablet beyond the door header and keep its face clear of the trim.
	var plaque=front+Vector3.UP*2.63-basis.z*.225
	marker.position=plaque-basis.z*.106
	marker.rotation.y=yaw+PI
	landmarks[id]=marker
	block(plaque,Vector3(2.21,.55,.18),"291e19",yaw)
	for side in [-1,1]:
		block(plaque+Vector3.UP*.25*side-basis.z*.094,Vector3(2.2,.028,.024),"9f7844",yaw)
		block(plaque+basis.x*.98*side+basis.z*.153,Vector3(.14,.46,.18),dark,yaw)
	for side in [-1,1]:
		var post=front+basis.x*side*w*.31
		block(post+Vector3.UP*1.43,Vector3(.17,2.86,.19),dark,yaw)
		block(post+Vector3.UP*.12,Vector3(.33,.37,.34),"686453",yaw)
		if id==5:continue
		for k in 2:
			var h=1.77+.17*sin(k+side)
			var loc=post-basis.x*side*k*.118-basis.z*(.13+.033*(k%2))
			block(loc+Vector3.UP*(2.32-h*.5),Vector3(.13,h,.049),fabric,yaw)
	# Keep tablets and boards beside the opening.
	front-=basis.x*(w*.5-.56)
	if id==7:
		for j in 7:
			var p=front+basis.x*(j-3)*.106-basis.z*.15
			block(p+Vector3.UP*1.1,Vector3(.093,.49,.12),dark,yaw)
			block(p+Vector3.UP*1.1-basis.z*.067,Vector3(.046,.28,.017),"b99151",yaw)
		block(front+Vector3.UP*.82,Vector3(.84,.13,.51),dark,yaw)
	elif id==31:
		for y in [.88,1.4,1.92]:block(front+Vector3.UP*y,Vector3(.83,.21,.18),dark,yaw)

const PROFILE=preload("res://scripts/street_profile.gd")

func _build_road_surfaces(land):
	var st=SurfaceTool.new()
	var verge=SurfaceTool.new()
	for surface in [st,verge]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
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

func streets():
	var roads=baked.get("roads")
	if not roads is Dictionary or not preload("baked_roads.gd").install(self,roads):
		_build_road_surfaces(get_node("../../Valley"))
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
func pave(st:SurfaceTool,verge:SurfaceTool,line:Array,half:float,idx:int,land):
	var grid=PROFILE.Grid.new() if land.terrain else null
	var offsets:Array[Vector2]=[]
	var loop=line.front()==line.back()
	for i in line.size():
		var p:Vector2=line[i]
		var prev=line[i-1] if i else (line[-2] if loop else p)
		var next=line[i+1] if i+1<line.size() else (line[1] if loop else p)
		var a=(p-prev).normalized().orthogonal()
		var b=(next-p).normalized().orthogonal()
		var m=(a+b).normalized()
		offsets.append(m/maxf(.62,m.dot(a if a!=Vector2.ZERO else b)))
	var cols=ceili(half*2/.36)
	st.set_color(Color("f5f5f5"))
	verge.set_color(Color("71685b"))
	var last:Array[Vector3]=[]
	for i in range(1,line.size()):
		var start:Vector2=line[i-1]
		var steps=ceili(start.distance_to(line[i])/.37)
		for j in range(0 if i==1 else 1,steps+1):
			var t=float(j)/steps
			var p:Vector2=start.lerp(line[i],t)
			var side:Vector2=offsets[i-1].lerp(offsets[i],t)*PROFILE.width_at(p,half)
			# First east-bank run is only 1.2 m. A full 1.5 m miter folds
			# the inside corner back into the river. Taper that side at the quay.
			if idx==0 and i==1:
				side=Vector2(-1.8,0).lerp(side,smoothstep(0.,1.,t))
			var inner:Vector2=side
			if idx==1 and line.size()>2 and i<=2:
				inner.x=1.05*t if i==1 else lerpf(1.05,side.x,t)
			var row:Array[Vector3]=[]
			var axis:=side.normalized()
			for k in range(-1,cols+2):
				var pt:Vector2=p+(inner if k<cols*.5 else side)*clampf(2.*k/cols-1.,-1.,1.)
				var y=PROFILE.surface(pt,land,grid)+idx*.002
				if idx==0 and i==1:y=lerpf(.043,y,smoothstep(0.,.23,t))
				if k<0 or k>cols:
					pt+=(signf(k-cols*.5)*axis)*.38
					y=minf(y-.11,PROFILE.ground(pt,land,grid)-.026)
				row.append(Vector3(pt.x,y,pt.y))
				if last and row.size()>1:
					var target:SurfaceTool=verge if k==0 or k>cols else st
					target.add_vertex(last[k])
					target.add_vertex(last[k+1])
					target.add_vertex(row[k])
					target.add_vertex(last[k+1])
					target.add_vertex(row[k+1])
					target.add_vertex(row[k])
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
	# Both rims turn with the paddles.
	var rim=preload("res://scenes/parts/joinery/timber.gd").new()
	for side in [-.41,.41]:
		for j in 12:
			var a=j*TAU/12
			var b=(j+1)*TAU/12
			rim.beam(Vector3(cos(a)*1.61,sin(a)*1.61,side),Vector3(cos(b)*1.61,sin(b)*1.61,side),.12,.14,"5d412a")
	var rings=MeshInstance3D.new()
	rings.mesh=rim.finish()
	wheel.add_child(rings)
	for z in [5.83,7.65]:
		block(Vector3(33,.05,z),Vector3(.32,2.69,.32),"483322")
		block(Vector3(33,1.12,z),Vector3(.58,.46,.44),"76573b")
	for z in [5.05,6.43,7.61]:
		block(Vector3(31.055,.49,z),Vector3(.78,.12,.12),"472f21")
		for x in [30.84,31.27]:block(Vector3(x,-.53,z),Vector3(.119,2.,.119),"583d27")
	for x in [30.79,31.32]:block(Vector3(x,.75,6.24),Vector3(.072,.38,3.2),"735238")
	block(Vector3(31.055,.58,6.24),Vector3(.57,.06,3.2),"47382c")
	block(Vector3(33,1.12,5.2),Vector3(.27,.27,3.4),"47382c")

func _process(dt):
	wheel.rotate_z(-dt*.32)

# Reserve the junctions and clue courtyard before adding blind corners.
const YardWork=preload("res://scenes/parts/joinery/yard_work.gd")
func clear_space(p,margin):
	if Rect2(-14.52,-49.65,7.94,13.8).has_point(p):return false
	if YardWork.occupied(p,margin):return false
	for frame in stall_frames.values():
		var local=frame.affine_inverse()*Vector3(p.x,0,p.y)
		if absf(local.x)<1.06+margin and absf(local.z+.43)<.43+margin:return false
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

const PROPS=[preload("res://scenes/parts/props/prop_ceramic_jar.tscn"),preload("res://scenes/parts/props/prop_woven_basket.tscn"),preload("res://scenes/parts/props/barrel.tscn"),preload("res://scenes/parts/props/crate.tscn"),preload("res://scenes/parts/props/prop_grain_sack.tscn")]
# Reserve the entire storage bay against each door landing.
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

# House-local side (-X or +X) and use. Keep the shopfronts clear.
const SHEDS={
	21:[-1,"fuel"], 33:[1,"fuel"], 25:[-1,"fuel"], 11:[1,"fuel"],
	19:[1,"stores"], 44:[1,"stores"],
}
const SHED_INSET=1.08
const SHED_OFFSET=.54
# Surveyed gaps keyed by road, segment and bank. Leave other verges open.
const BAYS={
	Vector3i(1,3,1):"pottery",
	Vector3i(2,7,1):"delivery",
	Vector3i(3,3,-1):"pottery", Vector3i(3,5,-1):"delivery",
	Vector3i(4,5,-1):"pottery", Vector3i(4,6,1):"delivery",
	Vector3i(5,3,-1):"fish",
	Vector3i(6,2,-1):"fish", Vector3i(6,5,-1):"delivery",
	Vector3i(7,4,-1):"delivery",
}
const TRAP=preload("res://scenes/parts/props/prop_bamboo_fish_trap.tscn")
const BASIN=preload("res://scenes/parts/props/prop_wash_basin.tscn")

func stock(asset,at,yaw):
	var prop=asset.instantiate()
	add_child(prop)
	prop.position=at
	prop.rotation.y=yaw

# Park behind the pottery. Seat the two wheel treads on the crossfall,
# keeping the original local transform of the bed collision.
func park_cart(center:Vector2,along:Vector2,land):
	var axle=center-along*.10
	var offset=-along.orthogonal()*.47
	var left=PROFILE.ground(axle-offset,land)
	var right=PROFILE.ground(axle+offset,land)
	var cart=preload("res://scenes/parts/props/prop_handcart.tscn").instantiate()
	cart.position=Vector3(center.x,(left+right)*.5,center.y)
	cart.basis=Basis(Vector3.UP,-along.angle())*Basis(Vector3.RIGHT,atan2(left-right,.94))
	add_child(cart)

func dress_bay(kind:String,p:Vector2,dir:Vector2,land):
	var yaw=-dir.angle()
	var foot=func(x:float):
		var pt=p+dir*x
		return Vector3(pt.x,PROFILE.ground(pt,land),pt.y)
	var base=foot.call(0.)
	if not base.is_finite():return
	roadside[p]=kind
	match kind:
		"pottery","fish","delivery":
			var goods={"pottery":[PROPS[0],PROPS[2],PROPS[0]],"fish":[TRAP,PROPS[1],TRAP],"delivery":[PROPS[4],PROPS[3],PROPS[2]]}[kind]
			for i in 3:
				var pos=foot.call((i-1)*.76)
				if not clear_space(Vector2(pos.x,pos.z),.35):continue
				stock(goods[i],pos,yaw+.09*(i-1))
				if i==1 and kind=="delivery":stock(PROPS[3],pos+Vector3.UP*.62,yaw+.07)
			return
		"indigo":
			var cloth=preload("res://scenes/parts/joinery/timber.gd").new()
			for s in [-1,1]:
				block(foot.call(s*.79)+Vector3.UP*.91,Vector3(.078,1.94,.078),"523625",yaw,true)
			block(base+Vector3.UP*1.79,Vector3(1.8,.064,.07),"805634",yaw)
			for k in 3:
				var x=(k-1)*.48
				block(base+Vector3(dir.x,0,dir.y)*x+Vector3.UP*1.84,Vector3(.39,.024,.12),"475365",yaw)
				preload("res://scenes/parts/joinery/frontage.gd").rag(cloth,Vector3(x,1.84,-.059),.39,1.19-.21*k,true)
			var folded=cloth.finish()
			for angle in [yaw,yaw+PI]:
				collect_part(folded,Transform3D(Basis(Vector3.UP,angle),base),false)
			stock(BASIN,base,yaw)
			return

	# Raised plank floor and a tiled lean-to. The logs or crates occupy the
	# lower bay. Local +Z faces the house, with the drip edge outboard.
	var m=preload("res://scenes/parts/joinery/timber.gd").new()
	var tr=Transform3D(Basis(Vector3.UP,yaw),base)
	var high=1.96 if kind=="stores" else 1.63
	var floor_y=.12
	for x in [-.94,.94]:
		for z in [-.31,.31]:
			var at=tr*Vector3(x,0,z)
			floor_y=maxf(floor_y,PROFILE.ground(Vector2(at.x,at.z),land)-base.y+.1)
	high+=floor_y-.12
	m.box(Vector3(0,high+.22,.486),Vector3(2.16,.14,.115),"583825")
	for s in [-1,1]:
		for z in [-.31,.31]:
			var at=tr*Vector3(.94*s,0,z)
			var ground=PROFILE.ground(Vector2(at.x,at.z),land)-base.y-.12
			var top=high+z*.42
			m.box(Vector3(.94*s,(ground+top)*.5,z),Vector3(.095,top-ground,.095),"583825")
		m.beam(Vector3(.94*s,high-.19,-.46),Vector3(.94*s,high+.19,.46),.107,.11,"774c32")
		m.box(Vector3(0,high+s*.13,.31*s),Vector3(2.12,.12,.1),"482c20")
	for i in 4:
		m.box(Vector3(0,floor_y-.047,(i-1.5)*.19),Vector3(1.96,.094,.183),"805637" if i%2 else "715039")
	for i in 16:
		var a=Vector3((i-7.5)*.148,high-.115,-.47)
		var b=a+Vector3(0,.394,.94)
		m.beam(a,b,.15,.063,["444945","525857","4b514e"][i%3])
		m.beam(a+Vector3.UP*.04,b+Vector3.UP*.04,.046,.046,"616562")
	if kind=="stores":
		for x in [-.45,.4]:
			stock(PROPS[3],tr*Vector3(x,floor_y,0),yaw)
			stock(PROPS[4 if x<0 else 1],tr*Vector3(x,floor_y+.62,0),yaw)
		collider(tr*Vector3(0,floor_y*.5,0),Vector3(1.96,floor_y,.74),yaw)
	else:
		# Stagger the split wood, with a few pieces already taken off the top.
		for row in 6:
			var count=[9,8,9,7,5,3][row]
			for j in count:
				var x=(j-(count-1)*.5)*.187+.093*maxi(0,row-2)
				var y=floor_y+.089+row*.157
				var length=.56+.12*sin(row*5+j)
				var center=Vector3(x,y,.034*cos(j+row))
				var bark=["543725","68412b","754931"][(j+row)%3]
				var heart=["bd8751","a57044","98653f"][(j+row*2)%3]
				var end=Vector3.BACK*length*.5
				for k in 6:
					var a=Vector3.RIGHT.rotated(Vector3.BACK,k*PI/3.)*.102
					var b=a.rotated(Vector3.BACK,PI/3.)
					m.quad(center+a-end,center+a+end,center+b+end,center+b-end,bark)
					for side in [-1,1]:
						var tip=center+side*end
						m.st.set_color(Color(heart))
						for v in [tip,tip+b,tip+a] if side>0 else [tip,tip+a,tip+b]:m.st.add_vertex(v)
		collider(tr*Vector3(0,(floor_y+.71)*.5,0),Vector3(1.96,floor_y+.71,.74),yaw)
	collect_part(m.finish(),tr,false)

var plots=[]
# Surveyed street trees (151f9dd): XZ, species, scale, variant seed.
# Road dressing must not reroll distant canopies. Recheck clearance at build time.
const STREET_TREES=[
	[Vector2(-6.2249794,-38.5799522),3,1.205581,2371849544],
	[Vector2(-42.4398117,-21.4539242),0,1.346006,2211106652],
	[Vector2(-24.7710094,-20.4645176),2,0.999486,2923416506],
	[Vector2(-45.4755554,3.9799614),1,1.140234,2864571582],
	[Vector2(-37.1609802,-47.4238167),0,1.022428,3150985419],
	[Vector2(-32.5532341,15.1688919),3,1.176912,2811478059],
	[Vector2(31.1748047,15.9677429),1,0.994701,1333595045],
	[Vector2(-44.6895676,-44.9949303),3,1.259920,1219237725],
	[Vector2(2.1610336,-32.6336975),2,0.873780,2273036495],
	[Vector2(38.8879318,-51.1764679),1,1.346914,245070340],
	[Vector2(-22.8,-62.1),1,0.964900,1673960645],
]

func detail():
	var land=get_node("../../Valley")
	YardWork.build(self,land)
	for id in SHEDS:
		var h=homes[id]
		var side=SHEDS[id][0]
		var center=h.transform*Vector3(side*(h.width*.5+SHED_OFFSET),0,SHED_INSET)
		var along=h.basis.z*side
		dress_bay(SHEDS[id][1],Vector2(center.x,center.z),Vector2(along.x,along.z),land)
	var grass=preload("res://scenes/parts/vegetation/grass.tscn").instantiate()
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
						var site=Vector3i(id,j,side)
						if site==Vector3i(1,2,1):
							# The dyer works south of the doorway, clear of its steps.
							dress_bay("indigo",p+Vector2(0,.94),dir,land)
						elif BAYS.has(site) and not blocks_approach(p,dir):
							dress_bay(BAYS[site],p,dir,land)
							if site==Vector3i(4,5,-1):park_cart(p-face*1.28+dir*.18,dir,land)
					else:
						var asset=PROPS[rng.randi_range(0,PROPS.size()-1)]
						if not blocks_approach(p,Vector2.ZERO):
							stock(asset,base-Vector3.UP*.05,yaw)
				for k in range(ceili(start.distance_to(end))):
					var pt=start+dir*k+face*side*(road[1]*.5+rng.randf_range(.13,.62))
					if not clear_space(pt,.07):continue
					for l in 3:
						var loc=preload("res://addons/procedural_scatter/placement.gd").jitter(rng,pt,Vector2(.41,.32))
						stamp(tuft,Transform3D(Basis(Vector3.UP,rng.randf()*TAU),Vector3(loc.x,PROFILE.ground(loc,land)-.012,loc.y)),12.)
	lane_markers(land)
	for site in STREET_TREES:
		var pt:Vector2=site[0]
		if not clear_space(pt,1.2):continue
		var scale_factor:float=site[2]
		# Hand-built properties are absent from plots. Reserve eaves and wind sway.
		var shop=Vector2(-7.25,-1.45)
		var clearance=minf(4.,(abs(pt-shop)-Vector2(2.95,2.85)).max(Vector2.ZERO).length())
		for frame in stall_frames.values():
			var local=frame.affine_inverse()*Vector3(pt.x,0,pt.y)
			clearance=minf(clearance,(Vector2(local.x,local.z+.43).abs()-Vector2(1.06,.43)).max(Vector2.ZERO).length())
		for id in SHEDS:
			var h=homes[id]
			var local=h.transform.affine_inverse()*Vector3(pt.x,0,pt.y)
			var offset=Vector2(local.x*SHEDS[id][0]-h.width*.5-SHED_OFFSET,local.z-SHED_INSET)
			clearance=minf(clearance,(abs(offset)-Vector2(.55,1.2)).max(Vector2.ZERO).length())
		for poly in plots:
			for edge in 4:
				clearance=minf(clearance,pt.distance_to(Geometry2D.get_closest_point_to_segment(pt,poly[edge],poly[(edge+1)%4])))
		if clearance<.95:continue
		var sapling=tree(Vector3(pt.x,FIELD.street(pt.x,pt.y)-.1,pt.y),site[1],scale_factor,site[3])
		# A leaning crown rarely occupies the corners of its bounding box.
		# Fit its swept radius and let narrow plots grow shorter saplings.
		var radius=.1
		if sapling.has_meta("master_kind"):
			# Face the long boughs down the high lane and along the well court.
			if pt.distance_to(Vector2(-15.1,6.43))<.1:sapling.rotation.y=2.59
			if pt.distance_to(Vector2(-19.05,-27.72))<.1:sapling.rotation.y=1.06
			radius=preload("masters/studies/placements.gd").radius(sapling.get_meta("master_kind"))
		else:
			for vertex in sapling.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				radius=maxf(radius,Vector2(vertex.x,vertex.z).length())
		var breadth=minf(scale_factor,clearance/(radius+.55))
		sapling.scale=Vector3(breadth,minf(scale_factor,breadth*1.55),breadth)
	# Give the old lantern a hook and shelter the clue crate.
	block(Vector3(-8.26,1.,-11.84),Vector3(.13,2.5,.13),"49342a")
	block(Vector3(-8.26,2.15,-11.53),Vector3(.13,.12,.75),"49342a")
	block(Vector3(-8.75,2.39,-11.55),Vector3(1.95,.22,1.46),"424443")
	block(Vector3(-9.61,1.,-11.84),Vector3(.13,2.7,.13),"49342a")

# Static landmark trim expressed in the same local frame as each doorway.
func landmark_trim(id:int,front:Vector3,basis:Basis,width:float):
	var trim=func(x,y,z,w,h,d,color):
		block(front+basis*Vector3(x,y,-z),Vector3(w,h,d),color,basis.get_euler().y)
	var edge=width*.31
	match id:
		7:
			for s in [-1,1]:
				var x=s*(width*.5-.25)
				trim.call(x,1.45,.24,.24,2.74,.24,"462721")
				for y in [.21,.39,2.73,2.85]:
					trim.call(x,y,.24,.46,.14,.46,"635e52" if y<1 else "5f3729")
				for i in 4:trim.call(s*(edge+.12*i),2.25+i*.13,.21,.14,.14,.31,"713e26")
				trim.call(s*edge,1.48,.117,.165,1.64,.035,"211b19")
				for i in 6:trim.call(s*edge,1+i*.2,.14,.051,.096,.014,"ad824b")
		31:
			for s in [-1,1]:
				trim.call(s*edge,2.33,.27,.79,.065,.11,"4f4034")
				for j in 5:
					var length=1.06+.44*abs(sin(j*3.7+s))
					trim.call(s*(edge+.113*(j-2)),2.31-length*.5,.28,.109,length,.024,"a99e82" if j%2 else "c0b597")
				trim.call(s*edge,1.67,.304,.044,.65,.017,"544839")
		5:
			for s in [-1,1]:
				for j in 4:
					trim.call(s*(edge+.14*j),1.4,.15,.062,2.24,.095,"6c4e32")
				for y in [.37,1.83,2.21]:trim.call(s*(edge+.21),y,.21,.67,.099,.083,"382718")

# Small non-interactive markers outside the walked ribbon, aligned to the local grade.
var waymarks:Dictionary={}
func lane_markers(land):
	for id in [3,4,8,9]:
		var route=PLAN.ROADS[id]
		var start=Vector2(route[2][0][0],route[2][0][1])
		var end=Vector2(route[2][1][0],route[2][1][1])
		var dir=(end-start).normalized()
		var yaw=-dir.angle()
		var along=Vector3(dir.x,0,dir.y)
		for f in [.41,.64,.32,.76]:
			var placed=false
			for side in [-1,1]:
				var pt=start.lerp(end,f)+dir.orthogonal()*side*(route[1]*.5+.42)
				if not clear_space(pt,.32) or blocks_approach(pt,dir):continue
				var base=Vector3(pt.x,PROFILE.ground(pt,land),pt.y)
				if not is_finite(base.y):continue
				if id==4:
					# A small well-side bucket hoist.
					for side_post in [-1,1]:
						block(base+along*.68*side_post+Vector3.UP*.59,Vector3(.085,1.9,.085),"503827",yaw)
					block(base+Vector3.UP*1.54,Vector3(1.53,.081,.081),"735139",yaw)
					block(base+Vector3.UP*1.23,Vector3(.03,.59,.03),"927a54",yaw)
					block(base+Vector3.UP*.79,Vector3(.35,.34,.35),"6f4d34",yaw)
					for y in [.65,.92]:block(base+Vector3.UP*y,Vector3(.37,.041,.37),"353232",yaw)
				else:
					stock({3:PROPS[1],8:PROPS[2],9:BASIN}[id],base,yaw)
				waymarks[id]=base
				placed=true
				break
			if placed:break
