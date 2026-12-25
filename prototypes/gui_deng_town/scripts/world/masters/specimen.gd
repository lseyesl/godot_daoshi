extends "crowns.gd"
## Authoring only. Each row defines a fixed insertion on the leader, the
## crown centre in metres and the reach of the foliage around that centre.
const LEADERS = [
	[0.,-.28,-.32,.23,.99,1.08,.71,-.26,-.57,-.41,.23,.62],
	[0.,.04,.14,.03,-.22,-.48,-.52,-.27,.24,.35,.08,-.22],
	[0.,.11,.42,.93,1.43,1.62,1.55,1.27,.93,.77,.92,1.19],
	[0.,.02,.08,.03,-.17,-.27,-.21,-.03,.16,.24,.18,.06]
]
const BOUGHS = [
	[[4,-2.63,2.57,.58,1.13],[4,-1.17,2.91,1.14,.92],[5,2.14,3.36,-.62,1.08],
	[5,1.26,3.14,1.2,.78],[6,-.15,3.79,-1.8,1.3],[7,-1.86,4.34,-.43,1.22],
	[8,-.86,4.58,1.4,.98],[9,1.62,5.21,.71,1.12],[10,.65,5.67,-1.,1.02]],
	[[4,-3.38,4.18,-.76,1.53],[4,-2.36,4.76,1.32,1.47],[5,2.79,3.89,.29,1.27],
	[5,.32,4.97,2.57,1.43],[5,1.13,4.38,-2.29,1.55],[6,-1.72,5.38,-2.04,1.56],
	[7,-1.83,5.92,.32,1.39],[8,1.71,5.76,1.3,1.25],[9,.85,6.04,-.87,1.32]],
	[[4,3.47,3.24,-.37,1.06],[4,2.41,3.51,1.62,1.04],[5,-1.12,3.83,.39,1.17],
	[5,1.28,4.21,-1.91,1.14],[6,.12,4.51,1.87,1.06],[7,2.8,4.65,.35,1.14],
	[7,-.68,4.93,-1.13,1.08],[8,.46,5.14,.73,1.13],[9,1.82,5.43,-.78,1.04]],
	[[3,-1.63,3.23,.49,1.11],[4,1.61,3.42,.13,1.15],[4,.18,3.82,-1.45,1.17],
	[5,-.13,4.21,1.34,1.06],[6,-1.19,4.82,-.88,1.18],[6,1.34,4.65,-.77,.93],
	[7,-.99,5.04,.84,1.02],[8,1.09,5.44,.62,1.13],[9,-.3,5.73,-.77,.98]]
]

static func make(kind:int,level:int)->ArrayMesh:
	var tree=new()
	tree.tag_parts=true
	tree.reduce_detail=level>0
	tree.landmark=kind==Species.LOCUST
	tree.tier=level
	var mesh:ArrayMesh=tree.build(kind,831+kind)
	if kind==Species.PINE:
		# Index after generating flat normals so only identical corners merge.
		tree.surface.create_from(mesh,0)
		tree.surface.index()
		mesh=tree.surface.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("ink.gdshader")
	mat.set_shader_parameter("brush_atlas",ATLAS)
	mat.set_shader_parameter("ink_sprig",preload("res://addons/procedural_trees/ink_sprig.svg"))
	mat.set_shader_parameter("species",kind)
	mat.set_shader_parameter("wind_strength",.8)
	mesh.surface_set_material(0,mat)
	mesh.custom_aabb=mesh.get_aabb().grow(.55)
	return mesh

func grow():
	bark=Color(["4b3c33","514136","504237","594638"][species])
	var width=[.34,.89,.32,.285][species]
	var path:Array[Vector3]=[]
	var widths:Array[float]=[]
	for i in 12:
		var t=i/11.
		path.append(Vector3(LEADERS[species][i],-.28+t*(6.88 if landmark else 6.14),.23*sin(7.*t)))
		widths.append(width*pow(1.03-t,1.18)+.038)
	if species==Species.PINE:
		path[0]=path[1]-Vector3.UP*.44
		widths[0]=.554
		widths[1]=.396
	if tier==0:
		sweep_wood(path,widths,14,true)
	else:
		bent_wood(path,widths,bark,[14,9,5,3][tier],true,true)
	if species==Species.PINE:
		_pine(path)
		return
	if tier<2:
		for j in (6 if landmark else 3):
			var d=radial([.31,2.15,4.96,1.51,3.62,5.81][j])
			var length=(1.69 if landmark else 1.07)*(1.-.13*(j%3))
			var ridge=d*length*.54+d.cross(Vector3.UP)*.16
			ridge.y=.135 if landmark else -.014
			bent_wood([path[1],ridge,d*length-Vector3.UP*.24],[width*.7,width*.34,.038],bark,7 if tier==0 else 4,true,true)
	for i in BOUGHS[species].size():
		var row=BOUGHS[species][i]
		var start=path[row[0]]
		var tip=Vector3(row[1],row[2],row[3])
		var d=(tip-start).slide(Vector3.UP).normalized()
		var side=d.cross(Vector3.UP)*(1. if i%2 else -1.)
		var knee=start.lerp(tip,.43)+side*(.22+.14*sin(i*3.7))
		knee.y+=.26 if species==Species.WILLOW else -.17
		var end=knee.lerp(tip,.58)-side*.15
		end.y-=.17+.13*cos(i*4.)
		var r=width*(.46-.026*i)
		if tier==0:
			sweep_wood([start,knee,end,tip],[r,r*.74,r*.42,.023],8)
		elif tier<3:
			bent_wood([start,knee,end,tip],[r,r*.74,r*.42,.023],bark,5 if tier==1 else 3)
		else:
			mark(Part.BRANCH)
			super.limb(start,tip,r,0.,3,bark)
		if tier<2:
			for signum in [-1,1]:
				var spur=end+side*signum*.42+Vector3.UP*.27
				bent_wood([end,spur,tip+side*signum*.52+Vector3.UP*.07],[r*.37,.032,.01],bark,5 if tier==0 else 3)
		if landmark and i in [0,2,3,5] and tier<3:
			ribbon(knee,end,i)
		_pad(tip,row[4]*[1.08,1.15,1.,1.18][species],leaf)
		if species==Species.WILLOW and i<7:_curtain(tip,row[4],d)
	_pad(path[-1],1.4,leaf)
	if landmark and tier<2:
		# One lightning scar with a short, splintered fork above the lower bough.
		var base=path[5]
		var joint=base+Vector3(-.9,.41,.91)
		var elbow=joint+Vector3(-.37,.73,.16)
		bent_wood([base,joint,elbow,elbow+Vector3(.11,.35,0.)],[.19,.14,.086,.027],bark,7)
		bent_wood([joint,joint+Vector3(-.6,-.06,.26),joint+Vector3(-.84,.17,.34)],[.095,.074,.02],bark,5)
		for i in 2:
			var p=path[i+2]
			var n=radial(1.12+i*1.65)
			var r=widths[i+2]
			bent_wood([p+n*r*.54,p+n*r,p+n*r*1.23+Vector3.UP*.1],[.29,.22,.135],bark.darkened(.18),9)
		# Two overlapping votive cords follow the taper of the trunk.
		for row in 2:
			var prev:Vector3
			for j in 33:
				var angle=j*TAU/32.
				var t=.21+row*.22+.135*sin(3.*angle+.3*row)
				var p=path[3].lerp(path[4],t)+radial(angle)*(lerpf(widths[3],widths[4],t)*1.075)
				if j>0:
					surface.set_uv2(Vector2(6.,0.))
					var dy=Vector3.UP*.049
					triangle(prev,p,prev+dy,Color.RED)
					triangle(p,p+dy,prev+dy,Color.RED)
				prev=p

func _pine(path:Array[Vector3]):
	# Let the root flares follow the tilted base before they touch the ground.
	if tier<2:
		for j in 5:
			var d=radial([.31,1.54,2.91,4.11,5.48][j])
			var span=[1.31,.76,1.02,.94,.82][j]
			var base=path[1].lerp(path[2],.13+.1*cos(j*2.4))
			var toe=path[1]+d*span
			toe.y=-.16
			var bend=base.lerp(toe,.51)+d.cross(Vector3.UP)*.109
			bend.y=.068
			var heel=bend.lerp(toe,.66)-d.cross(Vector3.UP)*.093
			heel.y=-.014
			bent_wood([base,bend,heel,toe],[.236,.162,.089,.027],bark,7 if tier==0 else 4,true,true)
	# The long, swept bough supports two fans. Keep its shallow double bend
	# and fork at every range, including the distant silhouette.
	var fork=Vector3(-.41,2.11,.36)
	for i in BOUGHS[Species.PINE].size():
		var row=BOUGHS[Species.PINE][i]
		var a:Vector3=path[row[0]]
		var b=Vector3(row[1],row[2],row[3])
		var side=(b-a).cross(Vector3.UP).normalized()
		var r=float([.143,.071,.096,.078,.088,.094,.064,.081,.059][i])
		var line:Array[Vector3]=[]
		var sizes:Array[float]=[]
		if i==0:
			line=[a,Vector3(.25,2.19,.22),fork,Vector3(-1.21,2.32,.14),Vector3(-1.87,2.28,.49),b]
			sizes=[r,.116,.092,.071,.047,.018]
		else:
			if i==1:a=fork
			var k=a.lerp(b,.29+.13*cos(i*2.17))+side*(.21*sin(i*4.))
			k.y+=.19*cos(i*2.81)
			var elbow=a.lerp(b,.72)-side*.14
			elbow.y-=.137+.078*sin(i*3.72)
			line=[a,k,elbow,b]
			sizes=[r,.71*r,.43*r,.013]
			if tier==3:
				line=[a,elbow,b]
				sizes=[r,.43*r,.013]
		if tier==0:
			sweep_wood(line,sizes,7 if i==0 else 5)
		else:
			bent_wood(line,sizes,bark,[7,4,3,3][tier])
		if tier<2 and i not in [3,6,8]:
			var origin=line[-3] if i in [0,4] else line[-2]
			var offset=side*(.44 if i%2 else -.39)
			var knot=origin.lerp(b,.54)+offset*.64+Vector3.UP*.09
			bent_wood([origin,knot,b+offset],[r*.32,.022,.009],bark,5 if tier==0 else 3)
		_pad(b,row[4]*1.08,leaf)
	_pad(path[-1],1.4,leaf)

func ribbon(a:Vector3,b:Vector3,index:int):
	surface.set_uv2(Vector2(6.,0.))
	var hue=Color("a23323")
	for k in 3:
		var p=a.lerp(b,.22+k*.3+.06*sin(index+k))
		var w=Vector3(.034,0.,.024).rotated(Vector3.UP,k*.73)
		var q=p+Vector3(.08*sin(k*4.+index),-.42-.12*cos(k),.04)
		var tip=q+Vector3(-.12,-.37-.22*sin(index*3.+k),.06)
		for next in [q,tip]:
			triangle(p-w,p+w,next+w,hue)
			triangle(p-w,next+w,next-w,hue)
			p=next
