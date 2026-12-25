extends "res://scripts/world/masters/crowns.gd"
## Branch inserts, tip coordinates and crown radii in metres, viewed from +Z.
const WILLOW=[
[6,-1.58,4.49,.82,1.57],[6,-2.77,5.04,-1.3,1.2],[5,4.77,3.57,-.65,1.47],
[7,3.69,5.22,1.68,1.64],[8,-.58,6.81,-.46,1.63],[8,1.23,5.75,-2.2,1.42],
[9,4.2,6.55,-.88,1.36],[9,1.31,7.31,.42,1.36],[6,-.92,3.66,-.3,.64]]
const PINE=[
[4,2.29,2.73,.48,1.28],[4,3.75,2.45,-.28,1.04],[4,1.24,2.93,-1.35,1.18],
[5,-2.17,3.76,.49,1.18],[5,-1.14,4.02,-1.27,1.24],[6,1.27,4.12,.77,1.06],
[7,1.91,4.01,-.82,.92],[8,-.37,5.18,.33,1.32],[8,.64,4.96,-.45,1.11]]

func grow():
	var willow:=species==2
	var trunk:Array[Vector3]
	var radii:Array[float]
	if willow:
		trunk=[Vector3(.0,-.47,0),Vector3(.24,.27,.06),Vector3(.97,.91,.09),
		Vector3(1.42,1.49,-.19),Vector3(2.26,1.97,-.28),Vector3(2.5,2.82,-.11),
		Vector3(1.78,3.47,.11),Vector3(1.49,4.13,.17),Vector3(1.99,4.89,.03),
		Vector3(1.36,5.41,-.07),Vector3(1.82,6.08,-.08),Vector3(1.31,7.31,.42)]
		radii=[1.,.81,.73,.69,.64,.54,.46,.37,.3,.23,.15,.039]
	else:
		trunk=[Vector3(0,-.38,0),Vector3(-.24,.35,0),Vector3(-1.04,1.12,.12),
		Vector3(-1.21,1.74,.27),Vector3(-.76,2.31,.03),Vector3(.12,2.72,-.14),
		Vector3(-.32,3.21,-.02),Vector3(-.46,3.76,.22),Vector3(.21,4.26,.03),Vector3(-.37,5.18,.33)]
		radii=[1.,.83,.69,.55,.43,.36,.28,.19,.116,.025]
	_wood(trunk,radii,true)
	if tier<3:
		for i in 6:
			var out=radial(i*1.047+.43)
			_wood([trunk[1],out*.84+Vector3.UP*.14,out*1.57-Vector3.UP*.23],[.41,.21,.035])
	var branches=WILLOW if willow else PINE
	for i in branches.size():
		var b=branches[i]
		var a=trunk[b[0]]
		var p=Vector3(b[1],b[2],b[3])
		var d=(p-a).slide(Vector3.UP).normalized()
		var side=d.cross(Vector3.UP)
		var r=.188-i*.013
		var m=a.lerp(p,.34)+side*.17-Vector3.UP*.19
		var e=a.lerp(p,.69)-side*.24+Vector3.UP*.06
		_wood([a,m,m.lerp(e,.61)+Vector3.UP*.26,e,p],[r,r*.78,r*.55,r*.37,.02])
		if tier<2:
			for j in [-1.,1.]:
				var q=p+side*j*.57-Vector3.UP*.04
				_wood([m,m.lerp(q,.42)-Vector3.UP*.18,q],[.069,.038,.008])
		if willow:
			_fall(p,b[4],d,i)
		else:
			_pad(p,b[4],leaf)

# Transport a fluted section along the axis. Bark grain UV follows the bends.
func _wood(path:Array[Vector3],width:Array[float],main:=false):
	surface.set_smooth_group(0)
	var points:Array[Vector3]=[]
	var widths:Array[float]=[]
	for i in path.size()-1:
		points.append(path[i])
		widths.append(width[i])
		if tier==0 or (main and tier==1):
			points.append(path[i].cubic_interpolate(path[i+1],path[maxi(0,i-1)],path[mini(path.size()-1,i+2)],.5))
			widths.append(lerpf(width[i],width[i+1],.5))
	points.append(path[-1])
	widths.append(width[-1])
	var n=int(([20,12,8,5] if main else [7,5,4,3])[tier])
	var frame=Vector3.BACK
	var prev=[]
	var length=0.
	for i in points.size():
		var axis=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		if absf(frame.dot(axis))>.99:frame=Vector3.UP
		frame=frame.slide(axis).normalized()
		var ring=[]
		var last=length
		if i:length+=points[i].distance_to(points[i-1])
		for j in n:
			var t=TAU*j/n
			var f=1.+(.11*sin(t*6.+length*.47)+.06*cos(3.*t)) if main else 1.
			ring.append(points[i]+frame.rotated(axis,t+length*.38)*widths[i]*f)
		if i:
			for j in n:
				for v in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
					var k=(j+int(v.x))%n
					surface.set_color(Color.WHITE)
					surface.set_uv(Vector2((j+v.x)/n,lerpf(last,length,v.y)))
					surface.set_uv2(Vector2(0. if main else 1.,0.))
					surface.add_vertex(ring[k] if v.y else prev[k])
		prev=ring
	surface.set_smooth_group(-1)

func _fall(p:Vector3,r:float,d:Vector3,index:int):
	var phase=detail.randf()*TAU
	var steps=int([7,5,4,3][tier])
	var broad=int([14,10,7,5][tier])
	var fine=int([22,11,6,3][tier])
	_ink_lobe(p,.49*r,.57,phase,leaf,6)
	for j in broad+fine:
		var sheet=j<broad
		var i=j if sheet else j-broad
		_paint_rng.seed=hash([index*1889+i*3119,int(sheet)*787])
		var out=radial(phase+i*GOLDEN_ANGLE+.11*sin(i*5.2))
		if i==0:out=(d+Vector3.BACK*.8).normalized()
		var reach=r*_paint_rng.randf_range(.71,1.12)
		var lift=r*_paint_rng.randf_range(.34,.68)
		var fall=r*_paint_rng.randf_range(.48,1.28)
		if not sheet and (i%4==0 or i%5==1):
			fall=minf(p.y-.78,r*_paint_rng.randf_range(1.75,3.61))*_paint_rng.randf_range(.68,1.)
		var width=r*(_paint_rng.randf_range(.5,.79) if sheet else _paint_rng.randf_range(.27,.49))
		width*=float([1.,1.21,1.52,1.88][tier])
		var value=clampf(.49-.31*out.x+.12*out.z+_paint_rng.randf_range(-.17,.13),.06,1.)
		if not sheet and i%9==0:value=.94
		var side=out.cross(Vector3.UP)
		var drift=_paint_rng.randf_range(-.25,.25)
		var a=p
		var wing=side*width*.35
		var tile=Vector2(i%4,2)
		for k in steps:
			var t=(k+1.)/steps
			var s=float(k)/steps
			var b=p+out*reach*(1.-pow(1.-t,1.57))+Vector3.UP*(lift*3.64*t*(1.-t)-fall*t*t*t)+side*drift*t
			var next=side.rotated(Vector3.UP,sin(float(i))*.87*t)*width*(.19+.83*sin(PI*t)+.32*t if sheet else 1.-.49*t)
			if sheet:
				next=next.rotated(out,.42*sin(i*5.6+index+t)*sin(t*PI))
				# A few loose blades lifted clear of the painted arc.
				if k==1 and tier<2 and i%2==0:
					var start=b-Vector3.UP*r*.09
					var tip=b+r*(out*.58+Vector3.UP*.09+side*.13)
					var across=(side+Vector3.UP*.61)*r*.38
					_leaf_strip(start,tip,across,across,tile,Color(.4,value*.96,.2),0.,1.,.09,.52)
				for v in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
					var u=lerpf(s,t,v.y)
					surface.set_uv(Vector2(v.x,u))
					surface.set_uv2(Vector2(7.,value))
					surface.set_color(Color(.2,.2,.2,1.-.62*u*u))
					surface.add_vertex(a.lerp(b,v.y)+wing.lerp(next,v.y)*(v.x-.5))
			else:
				var tone=Color(.4,value*.86,.2)
				_leaf_strip(a,b,wing,next,tile,tone,.031,.894,s*s,t*t)
			a=b
			wing=next
