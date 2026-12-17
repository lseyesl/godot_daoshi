@tool
extends RefCounted
const Kit=preload("sculpt.gd")
var rig:Skeleton3D
var joints:={}
var offset:=0.
var yaw:=0.
var stride:=0.
var speed:=0.
var gaze:=0.

func joint(id:String,parent:String,p:Vector3,m):
	var j=rig.get_bone_count()
	rig.add_bone(id)
	joints[id]=j
	if not parent.is_empty():rig.set_bone_parent(j,joints[parent])
	rig.set_bone_rest(j,Transform3D(Basis.IDENTITY,p))
	rig.set_bone_pose_position(j,p)
	var attach=BoneAttachment3D.new()
	rig.add_child(attach)
	attach.bone_name=id
	var skin=MeshInstance3D.new()
	skin.mesh=m.finish()
	attach.add_child(skin)

func build(h):
	rig=Skeleton3D.new()
	h.root.add_child(rig)
	var m=Kit.new()
	m.blob(Vector3.ZERO,Vector3(.102,.112,.244),"20202a",10)
	m.blob(Vector3(0,.017,.151),Vector3(.096,.118,.115),"181a24")
	m.rod(Vector3(0,.135,.18),Vector3(0,-.07,.237),.082,.019,"35333a")
	m.blob(Vector3(0,.015,-.154),Vector3(.106,.107,.126),"282631")
	joint("spine","",Vector3.UP*.255,m)
	m=Kit.new()
	m.blob(Vector3.ZERO,Vector3(.111,.103,.097),"22212c",10)
	for s in [-1,1]:
		m.blob(Vector3(.048*s,-.021,.049),Vector3(.06,.052,.05),"302e37")
		m.blob(Vector3(.022*s,-.032,.096),Vector3(.034,.024,.02),"4c4447")
		var tilt=Basis(Vector3.BACK,s*.28)
		m.blob(Vector3(.043*s,.005,.088),Vector3(.026,.014,.01),"eac25b",8,tilt)
		m.blob(Vector3(.043*s,.005,.098),Vector3(.004,.013,.003),"141317",6)
		m.blob(Vector3(.049*s,.011,.1),Vector3.ONE*.003,"fff9cc",5)
		for k in [-1,0,1]:
			m.rod(Vector3(.036*s,-.031,.108),Vector3(.147*s,-.04+k*.022,.12),.0015,.0003,"b8a795",3)
	m.rod(Vector3(0,-.019,.117),Vector3(0,-.032,.118),.013,.004,"915e59",4)
	joint("head","spine",Vector3(0,.116,.207),m)
	for s in [-1,1]:
		m=Kit.new()
		m.rod(Vector3.ZERO,Vector3(.029*s,.108,-.009),.055,.004,"191923",4)
		m.tri(Vector3(-.03,.005,.04),Vector3(.03,.005,.04),Vector3(.024*s,.083,.005),"946257")
		joint("ear"+str(s),"head",Vector3(.062*s,.061,0),m)
	for j in 4:
		var p=Vector3(.062 if j%2 else -.062,.0,.155 if j<2 else -.152)
		m=Kit.new()
		m.rod(Vector3.ZERO,Vector3.DOWN*.131,.043 if j<2 else .056,.028,"24232e")
		joint("leg"+str(j),"spine",p,m)
		m=Kit.new()
		m.rod(Vector3.ZERO,Vector3.DOWN*.126,.03,.02,"1c1c26")
		joint("shin"+str(j),"leg"+str(j),Vector3.DOWN*.125,m)
		m=Kit.new()
		m.blob(Vector3(0,0,.014),Vector3(.028,.023,.043),"302e38")
		joint("paw"+str(j),"shin"+str(j),Vector3.DOWN*.125,m)
	for j in 8:
		m=Kit.new()
		m.rod(Vector3.ZERO,Vector3.FORWARD*.065,.026-.0017*j,.025-.0017*j,"282733" if j<6 else "3b3844")
		joint("tail"+str(j),"" if not j else "tail"+str(j-1),Vector3(0,.294,-.206) if not j else Vector3.FORWARD*.059,m)

	# Rigidly weight each facet to one bone, with one shared draw surface.
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for attachment in rig.get_children():
		var index=attachment.get_bone_idx()
		var rest=rig.get_bone_global_rest(index)
		var mesh=attachment.get_child(0).mesh
		var arrays=mesh.surface_get_arrays(0)
		var order=arrays[Mesh.ARRAY_INDEX]
		if order==null:order=range(arrays[Mesh.ARRAY_VERTEX].size())
		for k in order:
			surface.set_bones(PackedInt32Array([index,0,0,0]))
			surface.set_weights(PackedFloat32Array([1,0,0,0]))
			surface.set_color(arrays[Mesh.ARRAY_COLOR][k])
			surface.set_normal(arrays[Mesh.ARRAY_NORMAL][k])
			surface.add_vertex(rest*arrays[Mesh.ARRAY_VERTEX][k])
		attachment.free()
	surface.index()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.93
	surface.set_material(mat)
	var body=MeshInstance3D.new()
	body.mesh=surface.commit()
	body.skin=rig.create_skin_from_rest_transforms()
	rig.add_child(body)
	body.skeleton=NodePath("..")

func turn(id:String,x:float,y:=0.,z:=0.):
	rig.set_bone_pose_rotation(joints[id],Quaternion.from_euler(Vector3(x,y,z)))

func animate(h,_i,t,_f):
	var dt:float=h.step
	var rest=h.behavior=="rest"
	var rub=h.behavior=="rub"
	var target:=0.
	if h.behavior=="guide":
		target=1. if h.near or offset>.05 else 0.
	elif h.behavior=="" and h.fright<6.:target=1.
	var old=offset
	offset=move_toward(offset,target,dt*(.53 if h.behavior=="guide" else .93)/maxf(.4,h.route.length())*2.)
	var move:Vector3=h.route*offset
	var distance:float=absf(old-offset)*h.route.length()
	stride+=distance*TAU/(.38*h.size_factor)
	speed=move_toward(speed,1. if distance>.00001 else 0.,dt*8.)
	var facing:float=atan2(h.route.x,h.route.z)
	if target<old:facing+=PI
	yaw=lerp_angle(yaw,facing,clampf(dt*12.,0.,1.))
	rig.transform=h.frame(move,yaw)
	h.ground_shadow(0,move,yaw)
	var look:Vector3=rig.transform.affine_inverse()*h.eye
	if h.reaction=="stare":look.x+=1.6
	gaze=lerp_angle(gaze,clampf(atan2(look.x,look.z),-1.12,1.12),minf(1.,dt*6.))
	var height:=.114 if rest else .244+speed*.009*sin(2.*stride)+.003*sin(t*3.)
	rig.set_bone_pose_position(0,Vector3.UP*height)
	turn("head",.31 if rest else -.08+.084*sin(t*2.),gaze*(1.-speed*.8),.39*sin(t*4.) if rub else .03)
	for s in [-1,1]:turn("ear"+str(s),.1*sin(t*5.+s),s*.2,s*.2*pow(maxf(0.,sin(t*2.+s)),8.))
	for j in 4:
		var cycle=fposmod(stride/TAU+[0.,.5,.65,.15][j],1.)
		var rise=sin(PI*maxf(0.,cycle-.54)/.46)*speed*.058
		var z=((.5-cycle/.54) if cycle<.54 else smoothstep(.54,1.,cycle)-.5)*.205*speed
		var y=height-.023-rise
		var bend=acos(clampf(Vector2(y,z).length()/.25,0.,1.))*(1. if j<2 else -1.)
		var aim=-atan2(z,y)
		turn("leg"+str(j),aim+bend)
		turn("shin"+str(j),-2*bend)
		turn("paw"+str(j),bend-aim)
	rig.set_bone_pose_position(joints.tail0,Vector3(0,height+.043,-.207))
	for j in 8:
		turn("tail"+str(j),(.09 if rest else .69) if j==0 else .14-.035*j,.19*sin(t*2.-j*.29)+(.31 if rest else 0.))
