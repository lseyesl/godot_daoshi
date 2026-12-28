extends "res://scripts/landscape_builder.gd"
## Permanent landmarks on the gate–inn–bridge walk, independent of scattering seeds.
const Modules = preload("res://scenes/parts/modules.gd")
const ROOF = preload("res://scenes/temple_parts/temple_gate_roof.tscn")
const ROCK = preload("res://addons/procedural_rocks/rock.gd")
const TREE_BASE = Vector3(-3.75, .84, 7.45)
var embers: Array[OmniLight3D]=[]
var roof_mesh:Mesh
var lantern_mesh:ArrayMesh
var inn_lamp: OmniLight3D
var shades:Dictionary={}

func _ready():
	rng.seed=1707
	gateway()
	plant_scholar()
	inn()
	bridge()
	market()
	quay_mist()
	desk()
	verges()
	hillside_markers(get_node("../../Valley"))
	finish()

func roof(p:Vector3, size:Vector3, yaw:=0.):
	if not roof_mesh:
		var piece=ROOF.instantiate()
		roof_mesh=preload("res://addons/environment_materials/weather.gd").compact_kit(piece.get_node("Visual").mesh)
		piece.free()
	var tr=Basis(Vector3.UP,yaw).scaled_local(size/Vector3(6.969,1.636,3.838))
	stamp(roof_mesh,Transform3D(tr,p-tr.y*2.7445))

func timber(a:Vector3,b:Vector3,width:float,tint:String):
	if not blocks.has(tint):
		block((a+b)*.5,Vector3.ONE*.01,tint)
	var basis=Basis.looking_at(b-a,Vector3.RIGHT if absf((b-a).normalized().y)>.98 else Vector3.UP)
	stamp(blocks[tint],Transform3D(basis.scaled_local(Vector3(width,width,a.distance_to(b)+.02)),(a+b)*.5))

func amber(p:Vector3):
	lantern(p)
	var light=get_child(-1) as OmniLight3D
	# Isolate the five route shades before static batching, including the inn blackout.
	var visual:MeshInstance3D=light.get_meta("hanger").get_node("Visual")
	if not lantern_mesh:lantern_mesh=compact_lantern(visual.mesh)
	visual.mesh=lantern_mesh
	for slot in visual.mesh.get_surface_count():
		var mat=visual.mesh.surface_get_material(slot)
		if mat is StandardMaterial3D and mat.emission_enabled:
			shades[light]=mat.duplicate()
			visual.set_surface_override_material(slot,shades[light])
			break
	embers.append(light)
	return light

func lamp_power(lamp,day:float,flash:float)->float:
	return lerpf(2.1,.42,day)*(.06 if lamp==inn_lamp and flash>.5 else 1.)

func set_lamps(day:float,flash:float):
	for lamp in embers:
		lamp.light_energy=lamp_power(lamp,day,flash)

func streamers(a:Vector3,b:Vector3,count:int,paper:bool):
	var last=a
	for j in range(1,count+1):
		var u=float(j)/count
		var knot=a.lerp(b,u)-Vector3.UP*.35*sin(PI*u)
		timber(last,knot,.026,"594332")
		last=knot
		if j==count or j%5==0:continue
		var tint=["b5ac92","948e7b","c7bda6"][j%3] if paper else ["972e22","74261e","a4442c"][j%3]
		var w=rng.randf_range(.14,.24) if paper else .085
		var h=rng.randf_range(.26,.84)
		var yaw=rng.randf_range(-.9,.9)
		block(knot-Vector3.UP*h*.5,Vector3(w,h,.016),tint,yaw)
		for side in [-1,1]:
			var end=rng.randf_range(.045,.22)
			block(knot-Vector3.UP*(h+end*.5)+Basis(Vector3.UP,yaw).x*side*w*.27,Vector3(w*.43,end,.016),tint,yaw)

func gateway():
	var base=Vector3(2.25,0,20.2)
	for signum in [-1,1]:
		var post=base+Vector3(signum*2.19,0,0)
		block(post+Vector3.UP*2.25,Vector3(.36,4.6,.39),"5b3329",0,true)
		block(post-Vector3.UP*.91,Vector3(1.03,1.78,1.12),"404842")
		for layer in 3:
			block(post+Vector3.UP*(.09+layer*.29),Vector3(.91-layer*.14,.33,.96-layer*.13),"565a51",.025*layer,true)
		for h in [3.5,4.17]:
			block(post+Vector3.UP*h,Vector3(.72,.19,.73),"392a20")
		timber(post+Vector3.UP*3.18,post+Vector3(-signum,4.09,0),.18,"503326")
		block(post+Vector3(signum*.86,2.99,0),Vector3(1.78,.19,.35),"453128")
		roof(post+Vector3(signum*.99,3.,0),Vector3(2.48,.78,1.77))
		amber(post+Vector3(-signum*.41,3.24,.42))
		for i in 4:
			var wall=post+Vector3(signum*(.82+i*.92),0,0)
			var h=1.65+rng.randf_range(-.32,.35)
			# Leave the west return short of the tea shop. Keep the seeded draws.
			if signum<0 and i>0:continue
			block(wall+Vector3.UP*(h*.5-.23),Vector3(.93,h+.4,.5),"88816e",0,true)
			for row in 5:
				block(wall+Vector3.UP*(row*.29-1.1),Vector3(.97,.31,.72),["404842","535447","626157"][row%3],.021*i)
			block(wall+Vector3.UP*h,Vector3(.96,.17,.71),"333c3b",.05*i)
		for k in 9:
			var rock=ROCK.build(1,rng.randi(),Vector3(.72,.66,.77),.78)
			var v=post+Vector3(signum*rng.randf_range(.36,3.8),-.04,rng.randf_range(.37,.88))
			if signum<0 and v.x< -1.:continue
			rock.set_meta("art_surface","rock_tinted")
			stamp(rock,Transform3D(Basis(Vector3.UP,k),v))
	var plaster=StandardMaterial3D.new()
	plaster.albedo_texture=preload("res://addons/material_library/textures/damaged_plaster.jpg")
	plaster.albedo_color=Color("b7b6a4")
	plaster.uv1_triplanar=true
	plaster.uv1_world_triplanar=true
	plaster.uv1_scale=Vector3.ONE*.36
	blocks["88816e"].material=plaster
	block(base+Vector3.UP*4.09,Vector3(5.5,.45,.46),"482b23")
	block(base+Vector3.UP*3.92+Vector3.BACK*.27,Vector3(2.36,.79,.19),"302a22")
	roof(base+Vector3.UP*4.28,Vector3(6.58,1.38,2.65))
	streamers(base+Vector3(-2.1,3.64,.24),base+Vector3(2.1,3.64,.24),15,true)
	var plaque=Label3D.new()
	plaque.text="歸 燈 鎮"
	plaque.font_size=108
	plaque.pixel_size=.0047
	plaque.modulate=Color("cead76")
	plaque.outline_size=0
	plaque.shaded=true
	add_child(plaque)
	plaque.position=base+Vector3(0,3.95,.377)

func plant_scholar():
	# The master includes both trunk cords and hanging ribbons.
	var tree := MeshInstance3D.new()
	tree.name = "ScholarTree"
	tree.mesh = preload("masters/studies/placements.gd").levels(TREE.Species.LOCUST)[0]
	tree.set_meta("master_kind", TREE.Species.LOCUST)
	tree.position = TREE_BASE
	add_child(tree)
	scholar_pit()
	# Preserve the scatter sequence after gateway() and the former hand-built tree.
	rng.state = -8618896413861684757

func scholar_pit():
	collider(TREE_BASE+Vector3.UP*1.35,Vector3(1.6,3.,1.65),0)
	for i in 20:
		var angle=i*TAU/20
		var p=TREE_BASE+Vector3(sin(angle),0,cos(angle))*1.48
		for j in (1 if i%4==0 else 2):
			block(p+Vector3.UP*(.27*j-.07),Vector3(.45,.28,.36),["50534a","5e6051","40493d"][i%3],angle)

# Retained for old/new comparison captures only.
func scholar_tree(tag_parts := false):
	# One twisted trunk, exposed root buttresses and a spreading, asymmetrical crown.
	var tree_mesh=preload("brush_tree.gd").new() if tag_parts else TREE.new()
	tree_mesh.shape.seed=831
	tree_mesh.landmark=true
	tree_mesh.tag_parts=tag_parts
	tree_mesh.detail.seed=831
	tree_mesh.pigment.seed=92
	tree_mesh.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	tree_mesh.surface.set_smooth_group(-1)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	tree_mesh.surface.set_material(mat)
	var bark=Color("624c37")
	var fork=Vector3(-.53,2.86,.3)
	tree_mesh.limb(Vector3.DOWN*.58,Vector3(.19,1.34,.03),1.03,.78,12,bark)
	tree_mesh.limb(Vector3(.19,1.13,.03),fork,.81,.62,11,bark)
	for j in 12:
		var d=Vector3(sin(j*2.4),0,cos(j*2.4))
		tree_mesh.buttress(Vector3.UP*1.53,d,1.58,.56,bark,sin(j*1.73))
		var elbow=fork+d*rng.randf_range(1.4,2.2)+Vector3.UP*rng.randf_range(.26,2.25)
		elbow.x=minf(elbow.x,.65)
		var crook=fork.lerp(elbow,.51)+d.rotated(Vector3.UP,1.2)*.34-Vector3.UP*.27
		tree_mesh.bent_wood([fork,crook,elbow],[.5,.36,.24],bark,8,j%3==1)
		for k in [-1,1]:
			var tip=elbow+d.rotated(Vector3.UP,.48*k)*rng.randf_range(1.6,3.25)+Vector3.UP*rng.randf_range(.25,2.15)
			# Lift the roof-facing boughs and keep the lower arms open.
			# Lot 2 lies east of the trunk, lot 13 to the southwest.
			var east := smoothstep(.1,1.8,tip.x)
			var west := smoothstep(1.2,3.4,-tip.x)*smoothstep(-1.,1.,tip.z)
			# Continue around the ends of the eaves instead of flattening the crown.
			var outside := east>.48 and absf(tip.z)>.86
			if outside:
				tip.z=signf(tip.z)*maxf(absf(tip.z),4.55 if tip.z>0 else 3.82)
			else:
				tip.x-=maxf(tip.x-.15,0.)*.85
			tip.x+=west*maxf(-tip.x-1.35,0.)*.8
			tip.y+=(.12 if outside else .94)*east+.9*west+.46*cos(j*2.4)
			tip.z+=signf(tip.z)*east*.95
			var joint=elbow.lerp(tip,.62)+Vector3.UP*(.49*k)
			if outside:
				joint.x=.45
				joint.z=tip.z*.8
			tree_mesh.bent_wood([elbow,joint,tip],[.26,.17,.074],bark,7)
			for m in 4:
				var leaf=tip+Vector3(rng.randf_range(-1.,1.),rng.randf_range(.4,1.33),rng.randf_range(-1.,1.))
				if not outside: leaf.x=minf(leaf.x,.48)
				tree_mesh.limb(tip,leaf,.08,.025,5,bark)
				tree_mesh.crown(leaf,1.2,1.1,.72-.24*east,Color(["3f5429","627335","718239","4b622e"][m]))
			if k==1 and j%2==0:streamers(TREE_BASE+elbow,TREE_BASE+tip,7,false)
	tree_mesh.surface.generate_normals()
	var landmark = tree_mesh.surface.commit()
	if tag_parts:
		landmark.set_meta("landmark_tree",true)
		landmark.surface_set_material(0,preload("town_trees.gd").profile().material(TREE.Species.LOCUST))
	stamp(landmark,Transform3D(Basis.IDENTITY,TREE_BASE))
	scholar_pit()
	for row in 3:
		# Follow the lean of the second trunk segment, closing at the same height.
		var last := Vector3.ZERO
		for j in 25:
			var v := j*TAU/24
			var y := 1.49+row*.11+sin(v+row)*.12
			var t: float = (y-1.13)/(fork.y-1.13)
			var center := Vector3(.19,1.13,.03).lerp(fork,t)
			var radius := lerpf(.81,.62,t)+.092
			var knot := TREE_BASE+center+Vector3(1.1*sin(v),0,1.02*cos(v))*radius
			if j>0: timber(last,knot,.093,"892e21")
			last=knot
	streamers(TREE_BASE+Vector3(-.87,1.93,.26),TREE_BASE+Vector3(.68,1.92,.59),8,false)

func inn():
	# The flood gauge reaches the lintel, with the last mark above head height.
	var gauge=Vector3(.39,0,-7.27)
	block(gauge+Vector3.UP*1.29,Vector3(.12,2.59,.17),"594332")
	for j in 24:
		block(gauge+Vector3(.065,.16+.1*j,0),Vector3(.02,.022,.15 if j%5==0 else .08),"c0aa82")
	block(gauge+Vector3(.069,2.37,0),Vector3(.02,.053,.17),"973f2f")
	inn_lamp=amber(Vector3(.48,2.3,-9.72))
	for z in [-10.61,-6.33]:
		block(Vector3(.29,2.1,z),Vector3(.18,4.34,.18),"473024")
		block(Vector3(.29,.16,z),Vector3(.33,.37,.36),"52574f")
		timber(Vector3(.27,2.29,z),Vector3(.91,2.97,z),.115,"46312a")
	# Retain the original three awnings. Sit the sign above the lintel, outside the drip edge.
	var props=get_parent().get_node("Props")
	props.get_node("inn_sign").position=Vector3(1.26,2.58,-8.5)
	props.get_node("lantern").position=Vector3(1.14,2.32,-7.31)
	block(Vector3(1.17,2.71,-8.5),Vector3(.19,.4,1.67),"4a3122")
	var label=Label3D.new()
	label.text="歸 燈 客 棧"
	label.font_size=92
	label.pixel_size=.00255
	label.outline_size=0
	label.shaded=true
	label.modulate=Color("f1cc82")
	label.rotation.y=PI*.5
	label.position=Vector3(1.365,2.733,-8.5)
	add_child(label)
	# Drip tiles, exposed rafters, missing tiles and projecting bracket ends.
	for j in 64:
		var z=-12.93+j*.14
		if j%4==0:
			timber(Vector3(.07,2.61,z),Vector3(1.21,2.30,z),.077,"452f24")
		if j in [2,3,21,43,60]:continue
		timber(Vector3(.11,2.84,z),Vector3(1.23,2.47,z),.092,["323b3c","414543","393f40"][j%3])
	for z in [-12.85,-10.04,-6.98,-4.13]:
		block(Vector3(.19,1.27,z),Vector3(.19,2.49,.21),"423028")
		for level in 3:
			block(Vector3(.29+level*.095,2.06+level*.13,z),Vector3(.34+level*.22,.105,.32),"543527")
		block(Vector3(.19,.17,z),Vector3(.4,.33,.38),"545650")
		block(Vector3(.19,.37,z),Vector3(.32,.13,.33),"63645c")
	for z in [-11.5,-5.5]:
		for row in 3:
			for j in 6:
				var at=Vector3(.153,row*.155+.076,z+(j-2.5)*.414+(row%2)*.074)
				block(at,Vector3(.21,.146,.405),["4d514c","575952","646454"][(j+row)%3])
		for j in 8:
			var px=.28+.18*abs(sin(j*6.7))
			var at=Vector3(px,.032,z+sin(j*4.)*1.21)
			block(at,Vector3(.135,.085,.115),"49513b",j*.3)

func bridge():
	var middle=Vector3(8.2,0,-22.5)
	roof(middle+Vector3.UP*4.24,Vector3(10.87,1.47,4.28))
	for side in [-1,1]:
		var p=middle+Vector3(0,0,side*1.22)
		block(p+Vector3.UP*4.15,Vector3(9.88,.27,.26),"39291f")
		for dx in [-4.42,-1.58,1.58,4.42]:
			var q=p+Vector3.RIGHT*dx
			block(q+Vector3.UP*2.09,Vector3(.21,4.21,.21),"57372a",0,true)
			# Stepped corbels and a weathered tie beam face, below the existing eave.
			block(q+Vector3.UP*4,Vector3(.52,.24,.5),"312923")
			block(q+Vector3.UP*3.82,Vector3(.40,.14,.36),"754332")
			block(q+Vector3.UP*3.70,Vector3(.30,.11,.3),"352724")
			block(q+Vector3.UP*3.95,Vector3(.88,.115,.33),"5e3829")
			for signum in [-1,1]:
				timber(q+Vector3.UP*3.25,q+Vector3(signum*.62,3.95,0),.105,"462b20")
			block(q+Vector3.UP*1.26,Vector3(.25,.10,.25),"352721")
			block(q+Vector3.UP*1.34,Vector3(.24,.048,.24),"7b3828")
			timber(q+Vector3.UP*3.39,q+Vector3(0,4.15,-side*.63),.14,"513226")
			if side==1:block(q+Vector3(0,4.15,-1.22),Vector3(.19,.18,2.93),"473326")
		amber(p+Vector3(-4.18,3.52,-side*.37))
	# Faded prayer ribbons hang over the eastern exit, above the walkable clearance.
	var saved=rng.state
	streamers(middle+Vector3(4.42,3.96,-1.22),middle+Vector3(4.42,3.96,1.22),9,false)
	rng.state=saved
	var willow=tree(Vector3(1.,-.12,-31),TREE.Species.WILLOW,1.28)
	# Leave wind clearance between the hanging branches and the paper workshop.
	willow.rotation.y=0.
	var depth=.01
	for level in preload("masters/studies/placements.gd").levels(TREE.Species.WILLOW):
		depth=maxf(depth,-level.get_aabb().position.z)
	willow.scale.z=minf(willow.scale.z,3.05/depth)
	for j in 55:
		var z=rng.randf_range(-42.,-26.)
		var p=Vector3(FIELD.banks(z).x+rng.randf_range(.2,.83),-.98,z)
		for k in 4:
			timber(p,p+Vector3(rng.randf_range(-.18,.18),rng.randf_range(.4,1.2),rng.randf_range(-.17,.17)),.028,"576343")

var kerb_count=0
var leaf_count=0
var verge_data:Dictionary={}
const VERGE_TINTS := ["353830","67665a","735533","847448","4e5332","77553a"]

func verges():
	var streets=get_node("../Terraces")
	var data=streets.baked.get("verges",{})
	if not data is Dictionary or data.get("start")!=rng.state or not data.get("frames") is Array \
			or not data.get("finish") is int or not data.get("kerbs") is int \
			or not data.get("slots") is PackedByteArray or data.frames.size()!=data.slots.size():
		data=build_verges(streets.get_node("Paving").mesh)
	if get_parent().get_parent().get_meta("bake_static",false):verge_data=data
	# Replay in the same order as contact sampling. The block batches share
	# insertion order with the rest of the walk, including the hill markers.
	var frames:Array=data.frames
	var slots:PackedByteArray=data.slots
	for i in frames.size():
		stamp(box_for(VERGE_TINTS[slots[i]]),frames[i])
	kerb_count=data.kerbs
	leaf_count=frames.size()-kerb_count*2
	rng.state=data.finish

func build_verges(paving:Mesh)->Dictionary:
	var start:=rng.state
	var frames:Array[Transform3D]=[]
	var slots:=PackedByteArray()
	var kerbs:=0
	var contacts=preload("res://scripts/paving_contacts.gd").new(paving)
	for line in preload("res://scripts/inn_influence.gd").gutters():
		var dir:Vector2=line[1]
		for k in line[2]:
			var v:Vector2=line[0]+dir*.51*k
			var tr=contacts.frame(v,dir,.235)
			if tr!=Transform3D.IDENTITY:
				# Preserve the projected joint spacing on inclines.
				var length=.49/sqrt(1.-tr.basis.x.y*tr.basis.x.y)
				frames.append(tr.scaled_local(Vector3(length,.024,.193)))
				frames.append(tr.translated_local(Vector3.UP*.02).scaled_local(Vector3(length-.01,.084,.089)))
				slots.append(0)
				slots.append(1)
				kerbs+=1
			for m in 4:
				var leaf=v+dir*rng.randf_range(-.32,.32)+dir.orthogonal()*rng.randf_range(-.42,.42)
				var axis=Vector2.from_angle(rng.randf()*TAU)
				if absf((leaf-v).dot(dir.orthogonal()))<.107:continue
				var bed=contacts.frame(leaf,axis,.054)
				if bed==Transform3D.IDENTITY:continue
				frames.append(bed.translated_local(Vector3.UP*.006).scaled_local(Vector3(.11,.008,.055)))
				slots.append(m+2)
	return {"start":start,"finish":rng.state,"frames":frames,"slots":slots,"kerbs":kerbs}

func market():
	var center=Vector3(.5,1.,11.46)
	for signum in [-1,1]:
		var post=center+Vector3(signum*1.65,0,.68)
		block(post+Vector3.UP*1.02,Vector3(.114,2.68,.13),"392e24",0,true)
		timber(post+Vector3.UP*2.33,post+Vector3(0,2.86,-1.67),.11,"58412c")
		timber(post+Vector3.UP*1.87,post+Vector3(-signum*.55,2.34,0),.084,"463226")
		for z in [-.33,.22]:
			block(center+Vector3(signum*1.33,.35,z),Vector3(.09,.91,.09),"483628")
	block(center+Vector3(0,2.33,.68),Vector3(3.62,.13,.13),"574333")
	block(center-Vector3.UP*.34,Vector3(3.66,.61,1.95),"4e4e43",0,true)
	block(center+Vector3.UP*.78,Vector3(3.18,.12,.82),"50402e",0,true)
	for i in 10:
		block(center+Vector3((i-4.5)*.364,-.33,.98),Vector3(.353,.55,.052),["554637","634f39","453a2d"][i%3])
	for y in [-.56,-.088]:
		block(center+Vector3(0,y,1.015),Vector3(3.67,.074,.058),"372a22")
	for j in 17:
		var v=center+Vector3((j-8)*.21,2.59,-.15)
		var tint=["695749","786c57","746450"][j%3]
		var cloth=Basis(Vector3.RIGHT,.31)
		if not blocks.has(tint):block(v,Vector3.ONE*.02,tint)
		if j==4 or j==13:continue
		stamp(blocks[tint],Transform3D(cloth.scaled_local(Vector3(.214,.04,1.94)),v))
		var length=rng.randf_range(.09,.35)
		block(v+Vector3(0,-.29-length*.5,.92),Vector3(.21,length,.035),tint)
	for j in 4:
		var prop=load(Modules.path(["prop_ceramic_jar","prop_woven_basket","prop_ceramic_jar","crate"][j])).instantiate()
		add_child(prop)
		prop.position=center+Vector3(-1.16+.7*j,.84 if j<3 else .01,.0 if j<3 else 1.)
		prop.rotation.y=j*.84
		if j==3:
			for y in [.08,.39]:
				for z in [-.255,.255]:
					block(prop.position+prop.basis*Vector3(0,y,z),Vector3(.55,.06,.047),"86633d",prop.rotation.y)


func quay_mist():
	var veil=ShaderMaterial.new()
	veil.shader=preload("res://assets/temple-ground-mist.gdshader")
	veil.set_shader_parameter("mist_color",Color(.45,.52,.53,.32))
	for i in 7:
		var plane=PlaneMesh.new()
		plane.size=Vector2(11.,17.)
		plane.material=veil
		stamp(plane,Transform3D(Basis(Vector3.RIGHT,.026*sin(i)),Vector3(8,-.48+.21*sin(i),-44.+9*i)))

func desk():
	for y in [.38,.94]:
		block(Vector3(-2.03,y,-9.99),Vector3(1.64,.057,.038),"422e22")
	for j in 3:
		var x=-2.03+(j-1)*.52
		block(Vector3(x,.74,-9.994),Vector3(.48,.24,.027),"714731")
		block(Vector3(x,.74,-9.96),Vector3(.1,.04,.049),"a57e43")
	# A partition behind the counter carries rent slips and seventeen oil marks.
	collider(Vector3(-3.34,1.37,-11.43),Vector3(4.48,2.77,.14),0.)
	for j in 21:
		block(Vector3(-5.47+.213*j,1.37,-11.43),Vector3(.21,2.77,.14),["48382b","48362c","4b392c"][j%3])
	for h in [.17,.87,2.59]:
		block(Vector3(-3.34,h,-11.34),Vector3(4.57,.11,.13),"33281f")
	for j in 3:
		var p=Vector3(-4.86+j*.87,1.81,-11.31)
		block(p,Vector3(.69,1.32,.055),"544532")
		block(p+Vector3.BACK*.04,Vector3(.54,1.16,.04),"ad976f")
		var slip=Label3D.new()
		slip.text=["沈照","壹宿","油錢"][j].insert(1,"\n")
		slip.modulate=Color("382019")
		slip.outline_size=0
		slip.font_size=80
		slip.pixel_size=.0039
		slip.shaded=true
		add_child(slip)
		slip.position=p+Vector3.BACK*.07
	block(Vector3(-2.02,1.78,-11.355),Vector3(1.49,.36,.054),"af9165")
	for j in 17:
		var mark=Vector3(-2.7+.063*j+.085*floori(j/5.),1.71,-11.325)
		timber(mark,mark+Vector3(.03,.15,0),.023,"532c1a")
	for j in 6:
		var p=Vector3(-2.7+j*.13,1.094,-10.48)
		block(p,Vector3(.124,.036,.27),"8c7754",.03*j)

func hillside_markers(land):
	# An offering niche on the uphill side, clear of the turn towards the falls.
	var p=Vector3(51.,0,-41.4)
	p.y=land.height(p.x,p.z)
	if not is_finite(p.y):p.y=field.surface(p.x,p.z,0)
	block(p-Vector3.UP*.18,Vector3(1.62,1.61,1.31),"534f46",0,true)
	block(p+Vector3.UP*.64,Vector3(1.8,.14,1.4),"777468")
	block(p+Vector3(0,1.22,.46),Vector3(1.46,1.13,.13),"412923")
	for side in [-1,1]:
		block(p+Vector3(side*.64,1.22,-.38),Vector3(.12,1.2,.13),"682d22")
		block(p+Vector3(side*.44,.85,-.3),Vector3(.085,.28,.085),"ae4b34")
	roof(p+Vector3.UP*1.78,Vector3(2.18,.78,1.86))
	block(p+Vector3(0,1.08,.12),Vector3(.45,.7,.19),"756556")
	inscribe("HillShrine","山\n神",p+Vector3(0,1.1,.015),PI,.0024)
	inscribe("Archive","閣 經 藏",Vector3(148.73,35.06,-27.),-PI*.5,.0028)
	block(Vector3(148.8,35.06,-27.),Vector3(.11,.55,1.97),"412923")
	# Leave an irregular procession of worn headstones above the traverse.
	for j in 11:
		var at=Vector3(72.6+(j%6)*.91,0,-24.74+sin(j*1.7)*.28-floorf(j/6.)*1.22)
		if field.nearest(Vector2(at.x,at.z),field.trail,true).x<1.2:continue
		at.y=land.height(at.x,at.z)
		if not is_finite(at.y):continue
		var yaw=PI+.38*sin(j*2.2)
		var h=1.24+.21*(j%4)
		block(at-Vector3.UP*.23,Vector3(.84,1.19,.82),"535346",yaw)
		block(at+Vector3.UP*h*.5,Vector3(.59,h,.2),"68695f",yaw)
		block(at+Vector3.UP*h,Vector3(.69,.12,.3),"82847b",yaw)
		block(at+Vector3.UP*(h+.074),Vector3(.55,.056,.235),"a4a498",yaw)
		var mark=at+Vector3.UP*(h*.67)-Basis(Vector3.UP,yaw).z*.107
		block(mark,Vector3(.08,.38,.017),"42443d",yaw)

func inscribe(id,text,at,yaw,scale_m):
	var label=Label3D.new()
	label.name=id
	label.text=text
	label.position=at
	label.rotation.y=yaw
	label.shaded=true
	label.outline_size=0
	label.pixel_size=scale_m
	label.font_size=86
	label.modulate=Color("d4b277")
	add_child(label)
