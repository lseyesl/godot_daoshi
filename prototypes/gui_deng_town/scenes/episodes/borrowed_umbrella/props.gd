extends Node3D
## Local +Z faces the street. All moving parts stay outside the scenery batch.
var rack:=Node3D.new()
var door:=Node3D.new()
var panel:=Node3D.new()
var writing:=Node3D.new()
var carving:=Node3D.new()
var sling:=Node3D.new()
var borrowed:=Node3D.new()
var veil:=MeshInstance3D.new()
var shadow:=Node3D.new()
var drip:MeshInstance3D
var rings:Array[MeshInstance3D]=[]
var age:=0.
var tremor:=0.
var town
const WOOD=Color("593a27")
const PAPER=Color("e6bd79")

func block(parent,pos:Vector3,size:Vector3,color:Color):
	return town.exploration.bridge.piece(parent,pos,size,color)

func rod(parent,a:Vector3,b:Vector3,width:float,color:Color):
	var p=block(parent,(a+b)*.5,Vector3(width,a.distance_to(b),width),color)
	p.quaternion=Quaternion(Vector3.UP,a.direction_to(b))

func canopy(parent,damaged:bool):
	# A loose fold: each paper facet runs from the ferrule to a bamboo rib.
	rod(parent,Vector3.ZERO,Vector3.UP*1.24,.032,WOOD)
	rod(parent,Vector3.UP*1.05,Vector3.UP*1.27,.061,Color("976134"))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	var tip:=Vector3.UP*.06
	for i in 16:
		var a:=TAU*i/16.
		var b:=TAU*(i+1)/16.
		var v:=Vector3(cos(a)*.17,.88,sin(a)*.17)
		var w:=Vector3(cos(b)*.17,.88,sin(b)*.17)
		rod(parent,tip,v,.009,WOOD)
		if damaged and i in [3,4]:continue
		st.set_color((Color("ad4730") if damaged else PAPER).darkened(.16*(i%2)))
		for q in [tip,w,v]:st.add_vertex(q)
		rod(parent,v,w,.012,WOOD)
	st.generate_normals()
	var paper:=MeshInstance3D.new()
	paper.mesh=st.commit()
	parent.add_child(paper)

func setup(host):
	town=host
	for n in [rack,door,borrowed,shadow]:
		add_child(n)
		n.set_meta("story_dynamic",true)
	rack.global_position=town.regions.inn.anchor.to_global(Vector3(2.38,.05,1.72))
	rack.rotation.y=PI*.5
	block(rack,Vector3(0,.05,0),Vector3(.97,.1,.42),WOOD)
	for x in [-.45,.45]:block(rack,Vector3(x,.35,0),Vector3(.06,.68,.08),WOOD)
	block(rack,Vector3(0,.67,-.11),Vector3(.96,.06,.06),WOOD)
	var dry:=Node3D.new()
	rack.add_child(dry)
	dry.position=Vector3(-.22,.1,0)
	canopy(dry,false)
	canopy(borrowed,true)
	borrowed.add_child(sling)
	for h in [.36,.73]:
		var radius:float=.018+h*.2
		for k in 12:
			var a:=TAU*k/12.
			var b:=a+TAU/12.
			rod(sling,Vector3(radius*cos(a),h,radius*sin(a)),Vector3(radius*cos(b),h,radius*sin(b)),.025,Color("886537"))
		rod(sling,Vector3(.04,h,radius),Vector3(.04,h+.03,.25),.044,WOOD)
	drip=block(rack,Vector3.ZERO,Vector3(.02,.085,.02),Color("87c4d4"))
	for i in 3:
		for x in [-.05,.05]:
			block(rack,Vector3(.2+x,.012,.28+i*.21),Vector3(.045,.014,.046),Color("31261f"))
	door.global_position=town.regions.shop.anchor.to_global(Vector3(-1.59,.015,-2.23))
	door.rotation.y=town.regions.shop.anchor.rotation.y-PI
	door.add_child(panel)
	var glow:=OmniLight3D.new()
	door.add_child(glow)
	glow.position=Vector3(-.35,1.65,.83)
	glow.light_color=Color("ffd28b")
	glow.omni_range=2.7
	glow.light_energy=.84
	for i in 6:
		block(panel,Vector3((i-2.5)*.17,1.,0),Vector3(.164,2.,.052),WOOD.darkened(.08*(i%3)))
	for x in [-.56,.56]:block(door,Vector3(x,1.,0),Vector3(.1,2.15,.12),Color("32251e"))
	for y in [.26,1.83,2.06]:block(door,Vector3(0,y,.055),Vector3(1.26,.088,.095),Color("37261c"))
	var sheet=block(panel,Vector3(.02,1.14,.051),Vector3(.19,.34,.018),PAPER)
	sheet.rotation.z=.14
	town.exploration.rite.lettering(sheet,"婆　我\n婆　回\n敲　一\n二　下",.048,Color("493023"))
	for i in 3:rod(panel,Vector3(-.3,.56+.036*i,.034),Vector3(-.11,.59+.036*i,.034),.012,PAPER)
	door.add_child(writing)
	writing.position=Vector3(0,.78,.065)
	town.exploration.rite.lettering(writing,"我跟师姐上山了",.12,PAPER)
	door.add_child(carving)
	carving.position=Vector3(.31,1.32,.05)
	rod(carving,Vector3.UP*.12,Vector3.DOWN*.12,.013,PAPER)
	for side in [-1,1]:
		rod(carving,Vector3.UP*.12,Vector3.RIGHT*.135*side,.014,PAPER)
		rod(carving,Vector3.ZERO,Vector3.RIGHT*.135*side,.014,PAPER)
	# Project a flat, fluted umbrella silhouette on the road.
	var ink:=StandardMaterial3D.new()
	ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.albedo_color=Color(.025,.022,.046,.76)
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var fan:=SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLES)
	fan.set_material(ink)
	for i in 24:
		fan.add_vertex(Vector3.ZERO)
		for k in [i+1,i]:
			var a:float=TAU*k/24.
			fan.add_vertex(Vector3(cos(a),0,sin(a)*.57)*(1.06-.1*(k%2)))
	var shade:=MeshInstance3D.new()
	shade.mesh=fan.commit()
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.add_child(shade)
	# A canopy edge crosses the writing until the answer moves it outside.
	var cloth:=SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	cloth.set_material(ink)
	for i in 10:
		for v in [Vector3(0,.97,.082),Vector3(-.5+.1*i,.68+.016*(i%2),.082),Vector3(-.4+.1*i,.68+.016*((i+1)%2),.082)]:
			cloth.add_vertex(v)
	veil.mesh=cloth.commit()
	veil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.add_child(veil)
	veil.hide()
	for i in [-1,1]:
		var stem=block(shadow,Vector3(0,0,.81) if i==1 else Vector3(.07,0,1.12),Vector3(.055,.006,.65) if i==1 else Vector3(.18,.006,.052),Color.BLACK)
		stem.material_override=ink
		stem.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.hide()
	for i in 2:
		var ring:=MeshInstance3D.new()
		var mesh:=TorusMesh.new()
		mesh.inner_radius=.128
		mesh.outer_radius=.145
		mesh.rings=24
		mesh.ring_segments=6
		var water:=StandardMaterial3D.new()
		water.albedo_color=Color("87aaa6")
		water.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material=water
		ring.mesh=mesh
		add_child(ring)
		rings.append(ring)
		ring.hide()

func floor_at(p:Vector3)->Vector3:
	var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.65,p-Vector3.UP*1.4,1)
	var hit=get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.get("position",p)+Vector3.UP*.024

func pulse(index:int,point:Vector3):
	var ring:=rings[index]
	ring.global_position=floor_at(point)
	ring.scale=Vector3(.4,.35,.4)
	ring.show()

func animate(delta:float,held:bool,done:bool,revealed:bool):
	age+=delta
	tremor=maxf(0.,tremor-delta)
	panel.position.z=sin(tremor*61.)*tremor*.12
	drip.visible=not held and not done
	drip.position=Vector3(.25,.8-.7*pow(fmod(age,1.),3.),.15)
	veil.visible=shadow.visible and not revealed and door.global_position.distance_to(shadow.global_position)<1.
	writing.visible=revealed or done
	carving.visible=done
	sling.visible=held
	borrowed.visible=not held or town.player.visible
	if held:
		var model=town.player.model
		borrowed.global_position=model.global_position+model.global_basis.orthonormalized()*Vector3(-.16,model.settings.capsule_height*.31,-.30)
		borrowed.global_basis=model.global_basis.orthonormalized()*Basis(Vector3.BACK,-.42+sin(age*34.)*.022*town.sky.effective_rain)
	else:
		var base=door if done else rack
		borrowed.global_position=base.to_global(Vector3(-.66,0,.34) if done else Vector3(.22,.1,0))
		borrowed.rotation=Vector3(-.24 if done else 0.,base.rotation.y,.15 if done else -.05)
	for ring in rings:
		if ring.visible:
			ring.scale+=Vector3(1,0,1)*delta*.65
			if ring.scale.x>1.4:ring.hide()
