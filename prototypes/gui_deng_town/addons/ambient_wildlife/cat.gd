@tool
extends RefCounted
const Kit=preload("sculpt.gd")
var rig:Skeleton3D
var joints:={}
var offset:=0.
var progress:=0.
var returning:=false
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
	m.loft([[-.275,.005,0,0],[-.244,.015,.071,.077],[-.193,.019,.104,.108],[-.133,.018,.105,.11],[-.062,.011,.091,.097],[.004,.004,.095,.107],[.068,.002,.1,.115],[.131,.012,.102,.121],[.177,.031,.095,.118],[.219,.052,.079,.087],[.251,.068,.051,.052],[.262,.073,0,0]],"222330","3d3842",24)
	for j in range(-3,4):
		m.vane(Vector3(.016*j,.112,.224),Vector3(.021*j,-.086+.009*abs(j),.193),.023,"383441","292935")
	joint("spine","",Vector3.UP*.255,m)
	m=Kit.new()
	m.loft([[-.097,0,0,0],[-.075,.006,.073,.073],[-.035,.009,.104,.092],[.009,.005,.111,.095],[.044,.001,.098,.085],[.073,-.004,.079,.07],[.091,-.015,.048,.053],[.104,-.022,0,0]],"242532","37343d",24)
	m.blob(Vector3(0,-.051,.082),Vector3(.039,.022,.027),"66575a",12)
	m.blob(Vector3(0,-.007,.084),Vector3(.025,.036,.025),"373540",12)
	for s in [-1,1]:
		m.blob(Vector3(.048*s,-.021,.049),Vector3(.06,.052,.05),"302e37")
		m.blob(Vector3(.022*s,-.032,.096),Vector3(.034,.024,.02),"4c4447")
		for j in 4:
			m.vane(Vector3(.065*s,.011-.011*j,.075),Vector3((.127-.005*j)*s,-.013-.017*j,.009),.016,"292734","383440",Vector3.BACK)
		m.arc([Vector3(.019*s,.026,.093),Vector3(.047*s,.032,.087),Vector3(.084*s,.041,.051)],[.003,.007,0.],"514853")
		m.arc([Vector3(0,-.032,.117),Vector3(0,-.045,.115),Vector3(.025*s,-.048,.11)],[.001,.002,0.],"18131a")
		var tilt=Basis(Vector3.BACK,s*.28)
		m.blob(Vector3(.043*s,.005,.088),Vector3(.026,.014,.01),"d7a449",14,tilt)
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
		for j in 4:
			m.vane(Vector3(-.018*s,.008,.041),Vector3(s*(.014+.007*j),.03+.012*j,.023),.006,"625059","443742",Vector3.BACK)
		joint("ear"+str(s),"head",Vector3(.062*s,.061,0),m)
	for j in 4:
		var p=Vector3(.062 if j%2 else -.062,.0,.155 if j<2 else -.152)
		m=Kit.new()
		m.blob(Vector3(0,-.016,0),Vector3(.045,.085,.051) if j<2 else Vector3(.055,.098,.065),"262631",12)
		m.arc([Vector3.ZERO,Vector3.DOWN*.058,Vector3.DOWN*.101,Vector3.DOWN*.135],[.043 if j<2 else .056,.043,.032,.028],"252530",12)
		m.blob(Vector3.DOWN*.124,Vector3.ONE*.029,"262631",10)
		joint("leg"+str(j),"spine",p,m)
		m=Kit.new()
		m.arc([Vector3.ZERO,Vector3.DOWN*.046,Vector3.DOWN*.091,Vector3.DOWN*.126],[.03,.025,.019,.022],"1c1c26",12)
		joint("shin"+str(j),"leg"+str(j),Vector3.DOWN*.125,m)
		m=Kit.new()
		m.blob(Vector3(0,0,.014),Vector3(.028,.023,.043),"302e38")
		for toe in [-1,0,1]:
			m.blob(Vector3(.014*toe,-.006,.041-.004*abs(toe)),Vector3(.012,.014,.018),"403c45",10)
		joint("paw"+str(j),"shin"+str(j),Vector3.DOWN*.125,m)
	for j in 8:
		m=Kit.new()
		m.rod(Vector3.ZERO,Vector3.FORWARD*.065,.026-.0017*j,.025-.0017*j,"282733" if j<6 else "3b3844",12)
		m.blob(Vector3.FORWARD*.058,Vector3.ONE*(.025-.0017*j),"282733" if j<6 else "3b3844",10)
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
			surface.set_uv(arrays[Mesh.ARRAY_TEX_UV][k])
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
	var facing:float=atan2(h.route.x,h.route.z)
	if target<offset:returning=true
	if target>offset:returning=false
	if returning:facing+=PI
	if h.behavior in ["","wait"] and offset==0. and target==0. and h.eye.length_squared()>.04:
		facing=atan2(h.eye.x,h.eye.z)
	if dt==0.:yaw=facing
	yaw=rotate_toward(yaw,facing,dt*5.6)
	var alignment=maxf(0.,cos(facing-yaw))
	progress=move_toward(progress,target,dt*(.66 if h.behavior=="guide" else 1.17)*alignment/maxf(.4,h.route.length()))
	offset=smoothstep(0.,1.,progress)
	var move:Vector3=h.refuge.cover(h,0)*offset
	var distance:float=absf(old-offset)*h.route.length()
	var agent=h.motion.agents[0]
	var last:Vector3=agent.pos
	move=h.motion.steer(h,0,move,yaw,h.fright>9.,2.1)
	if not h.showcase:
		yaw=agent.yaw
		distance=move.distance_to(last)
	stride+=distance*TAU/(.38*h.size_factor)
	speed=move_toward(speed,clampf(distance/maxf(.001,dt*.72),0.,1.),dt*10.)
	rig.transform=h.frame(move,yaw)
	h.ground_shadow(0,move,yaw)
	var look:Vector3=rig.transform.affine_inverse()*h.eye
	if look.z<0. and absf(look.x)<.24:look.x=.24 if gaze>=0. else -.24
	if h.reaction=="stare":look.x+=1.6
	gaze=lerp_angle(gaze,clampf(atan2(look.x,look.z),-1.12,1.12),minf(1.,dt*6.))
	var height:=.114 if rest else .244+speed*.009*sin(2.*stride)+.003*sin(t*3.)
	rig.set_bone_pose_position(0,Vector3.UP*height)
	var nose:=smoothstep(0.,.23,agent.eat)*(.6+.07*sin(t*13.))
	turn("head",.31 if rest else nose-.08+.084*sin(t*2.),gaze*(1.-speed*.8),.39*sin(t*4.) if rub else .03)
	for s in [-1,1]:turn("ear"+str(s),.1*sin(t*5.+s),s*.2,s*.2*pow(maxf(0.,sin(t*2.+s)),8.))
	for j in 4:
		var cycle=fposmod(stride/TAU+[0.,.5,.65,.15][j],1.)
		var rise=sin(PI*maxf(0.,cycle-.54)/.46)*speed*.058
		var z=((.5-cycle/.54) if cycle<.54 else smoothstep(.54,1.,cycle)-.5)*.205*speed
		var hip=rig.get_bone_rest(joints["leg"+str(j)]).origin
		var contact=h.motion.foot(h,rig.transform,hip+Vector3.BACK*z)
		var y=height-.023-rise-contact
		var bend=acos(clampf(Vector2(y,z).length()/.25,0.,1.))*(1. if j<2 else -1.)
		var aim=-atan2(z,y)
		turn("leg"+str(j),aim+bend)
		turn("shin"+str(j),-2*bend)
		turn("paw"+str(j),bend-aim)
	rig.set_bone_pose_position(joints.tail0,Vector3(0,height+.043,-.207))
	var base=rig.transform*Vector3(0,height+.043,-.207)
	var free=h.motion.reach(h,0,base,rig.transform*Vector3(0,height+.25,-.68),.028)
	for j in 8:
		turn("tail"+str(j),(.09 if rest else .69)+(1.-free)*.92 if j==0 else .14-.035*j,(.12+.11*speed)*sin(t*2.-j*.29)+.07*sin(t*3.7-j*.4)+(.31 if rest else 0.))
