extends "grain.gd"
## Two site-specific branch drawings in metres. The northern ginkgo opens
## towards the square. The scholar tree follows the axis of the narrow lane.
const SQUARE := Basis(Vector3(-.883,0,.469),Vector3.UP,Vector3(-.469,0,-.883))

func grow():
	grain.clear()
	tag_parts=true
	if species==Species.GINKGO:
		_autumn()
	else:
		_scholar()

# A line is a chain of x,y,z,r control points with a common axis in all
# tiers. Reduce the radial sampling independently of the centreline.
func _line(rows:Array,main:=false):
	var points:Array[Vector3]=[]
	var radii:Array[float]=[]
	for row in rows:
		var p=Vector3(row[0],row[1],row[2])
		if species==Species.GINKGO:
			p.y+=.31*smoothstep(3.,6.,p.y)
			p=SQUARE*p
		points.append(p)
		radii.append(row[3] if main else row[3]*lerpf(1.,.54,smoothstep(.025,.22,row[3])*.42))
	if species==Species.LOCUST:
		_fluted(points,radii,main,[16,12,7,5][tier] if main else [7,5,3,3][tier])
		return points.back()
	var sides:int=[14,10,6,4][tier] if main else [7,5,3,3][tier]
	if tier<2 and (main or radii[0]>.12):
		sweep_wood(points,radii,sides,main)
	else:
		bent_wood(points,radii,bark,sides,main,main)
	return points.back()

func _autumn():
	bark=Color("645044")
	var tip=_line([
		[0,-.25,0,.59],[0,.22,0,.43],[-.04,.86,-.03,.31],[-.22,1.46,.03,.285],
		[-.53,1.99,.13,.26],[-.52,2.43,.15,.24],[-.29,2.98,.01,.225],
		[.04,3.47,-.08,.195],[.18,3.99,-.11,.158],[.12,4.42,-.08,.135],
		[.48,4.92,.04,.103],[.52,5.32,.07,.08],[.94,5.88,.05,.06],
		[.96,6.36,-.06,.037],[1.23,6.61,-.18,.012]],true)
	_roots(false)
	_bouquet(tip,.96)
	# Long, rising arm above the approach to the square.
	_bough([[-.29,2.98,.01,.15],[.38,3.39,-.2,.129],[.91,3.48,-.18,.096],
		[1.17,3.84,-.21,.088],[1.34,3.95,-.29,.08],[1.94,4.1,-.45,.063],[2.46,4.48,-.34,.045],
		[2.79,4.66,-.33,.039],[2.81,4.96,-.39,.037],[3.37,5.12,-.31,.018],[3.71,5.34,-.28,.009]],.61)
	_bough([[1.34,3.95,-.29,.061],[1.57,4.42,-.17,.044],[2.17,4.62,.21,.013]],.72)
	_bough([[1.94,4.1,-.45,.052],[2.56,4.05,-.71,.029],[2.95,4.26,-.84,.014]],.54)
	_bough([[.91,3.48,-.18,.069],[1.37,3.94,.36,.047],[1.88,3.97,.73,.014]],.67)
	_bough([[2.46,4.48,-.34,.032],[2.81,4.68,-.88,.02],[3.22,4.7,-1.23,.008]],.44)
	# The nearer, lower branches frame the door rather than blocking it.
	_bough([[-.52,2.43,.15,.089],[-.9,2.83,.26,.064],[-1.29,2.9,.19,.036],[-1.62,3.19,.41,.012]],.64)
	_bough([[-.9,2.83,.26,.044],[-1.03,3.32,.13,.03],[-.92,3.43,-.05,.014]],.53)
	_bough([[-.52,2.43,.15,.074],[-.05,2.56,.27,.055],[.23,2.72,.51,.041],[.52,2.68,.71,.033],[1.02,2.53,1.,.011]],.48)
	_bough([[.04,3.47,-.08,.102],[-.52,3.72,-.41,.07],[-.68,4.39,-.66,.053],[-1.15,4.3,-.82,.015]],.9)
	_bough([[-.68,4.39,-.66,.049],[-.57,4.83,-.74,.031],[-.75,5.14,-.94,.012]],.76)
	_bough([[.18,3.99,-.11,.094],[.77,4.6,-.36,.064],[1.03,4.75,-.87,.042],[1.24,5.11,-1.54,.014]],1.05)
	# Main ascending fans leave a sliver of sky over the long arm.
	_bough([[.12,4.42,-.08,.093],[.79,4.73,.37,.066],[1.34,5.19,.7,.056],
		[1.55,5.78,.86,.038],[2.34,6.29,.73,.015]],.84)
	_bough([[1.34,5.19,.7,.04],[1.69,5.29,1.28,.019],[1.93,5.54,1.43,.011]],.66)
	_bough([[.48,4.92,.04,.079],[-.08,5.32,.47,.055],[-.62,5.39,.83,.037],[-.94,5.77,1.13,.013]],.89)
	_bough([[.52,5.32,.07,.053],[.27,5.75,-.56,.038],[-.03,6.18,-.71,.012]],1.09)
	_bough([[.94,5.88,.05,.051],[1.43,6.09,.25,.033],[2.02,6.26,.07,.019],[2.77,6.44,-.38,.01]],.67)
	_bough([[.94,5.88,.05,.042],[.68,6.13,.48,.025],[.49,6.45,1.02,.012]],.87)
	_bough([[.18,3.99,-.11,.085],[.41,4.63,.69,.049],[.27,4.91,1.23,.035],[.52,5.28,1.84,.012]],.97)
	if tier<2:_litter()

func _scholar():
	bark=Color("645649")
	# The heavy shoulder turns into a much lighter, crooked central leader.
	# Knot positions double as exact insertion points for the scaffold limbs.
	var tip=_line([
		[0,-.28,0,1.03],[.02,.16,0,.94],[.11,.76,-.03,.75],
		[-.01,1.19,0,.716],[.07,1.63,.03,.686],[-.01,2.06,.01,.651],
		[-.44,2.53,.07,.556],[-.72,2.96,.06,.455],[-.68,3.37,-.08,.362],
		[-.63,3.71,-.18,.316],[-.94,4.11,-.29,.258],[-1.14,4.43,-.38,.188],
		[-1.01,4.81,-.45,.151],[-.86,5.17,-.47,.132],[-.98,5.66,-.36,.09],
		[-.75,6.08,-.18,.057],[-.85,6.69,.06,.018]],true)
	if tier<3:_cords()
	_roots(true)
	if tier<3:
		_burl_cavity()
		_streamers()
	_bouquet(tip,.85)
	# Splintered lightning scar. Keep a bare slot between it and the canopy.
	_line([[-.01,2.06,.01,.33],[.18,2.52,.24,.243],[.61,2.72,.39,.18],
		[.88,2.97,.49,.099],[1.02,3.17,.54,.024]])
	if tier<2:
		_line([[.61,2.72,.39,.096],[.74,3.01,.51,.053],[.91,3.19,.61,.009]])
		_line([[.61,2.72,.39,.107],[.95,2.93,.41,.06],[1.09,3.1,.45,.01]])
	# The long left arm forks downwards, with red ribbons hanging in its lee.
	_bough([[-.44,2.53,.07,.365],[-1.03,2.95,.15,.27],[-1.52,3.07,.32,.185],
		[-1.88,2.98,.53,.137],[-2.06,2.75,.95,.078],[-2.16,2.82,1.54,.017]],.58)
	_bough([[-1.52,3.07,.32,.167],[-1.99,3.21,.43,.103],[-2.12,3.5,.5,.068],
		[-2.03,3.88,.57,.028]],.76)
	_bough([[-1.88,2.98,.53,.094],[-1.61,2.89,.86,.047],[-1.5,2.67,1.17,.013]],.41)
	_bough([[-.63,3.71,-.18,.225],[-1.12,3.94,.22,.165],[-1.34,4.21,.45,.123],
		[-1.78,4.32,.65,.089],[-1.94,4.59,.91,.039],[-2.02,4.51,1.27,.012]],.72)
	_bough([[-1.34,4.21,.45,.089],[-1.37,4.53,.76,.051],[-1.5,4.71,.99,.02]],.59)
	# A lit, low shelf faces across the alley, below a thinner high spray.
	_bough([[-1.01,4.81,-.45,.138],[-.63,5.04,-.21,.112],[-.31,4.96,.08,.081],
		[.04,5.14,.2,.057],[.49,5.09,.4,.028],[.58,4.96,1.12,.011]],.87)
	_bough([[-.31,4.96,.08,.078],[.04,4.67,.34,.048],[.38,4.49,.86,.016]],.56)
	_bough([[-.98,5.66,-.36,.113],[-.48,5.89,-.19,.085],[-.08,5.99,-.1,.072],
		[.19,6.41,.17,.04],[.69,6.4,.68,.013]],.78)
	_bough([[-1.14,4.43,-.38,.137],[-1.56,4.93,-.51,.093],[-1.84,5.27,-.94,.057],[-1.8,5.85,-1.34,.021]],.86)
	_bough([[-.98,5.66,-.36,.099],[-1.43,5.94,-.32,.062],[-1.54,6.18,.31,.017]],.85)
	_bough([[-.75,6.08,-.18,.059],[-.53,6.23,.78,.04],[-.5,5.82,1.18,.018]],.90)
	# Depth along the lane supplies mass while the east-facing eaves stay clear.
	_bough([[-.72,2.96,.06,.224],[-.65,3.45,-.76,.164],[-.04,3.81,-1.67,.103],
		[.44,3.68,-2.24,.064],[.61,3.9,-3.03,.018]],.84)
	_bough([[-.04,3.81,-1.67,.11],[-.38,4.13,-2.13,.074],[-.21,4.17,-3.4,.022]],.8)
	_bough([[-.94,4.11,-.29,.144],[-1.32,4.44,-1.12,.098],[-1.46,4.24,-2.39,.062],[-1.78,4.19,-3.23,.018]],.85)
	_bough([[-1.01,4.81,-.45,.102],[-.63,5.31,-1.65,.082],[-.7,5.41,-2.58,.024]],.8)
	_bough([[-.63,3.71,-.18,.154],[-.97,3.94,.75,.131],[-1.41,3.73,1.76,.067],[-1.64,3.65,2.48,.018]],.75)
	_bough([[-.98,5.66,-.36,.12],[-1.31,5.86,.67,.083],[-1.32,5.71,1.33,.049],[-1.41,5.35,1.5,.016]],.8)
	_bough([[-1.03,2.95,.15,.117],[-1.54,3.12,-.57,.083],[-1.87,3.13,-1.1,.04],[-1.98,3.31,-1.67,.011]],.62)

func _bough(rows:Array,size:float):
	_bouquet(_line(rows),size)

# Unbroken, forked leaf fans. Keep the same outer sprays even at distance.
# A narrow lane asks for more depth along Z instead of a compressed trunk.
func _bouquet(p:Vector3,size:float):
	var old=species==Species.LOCUST
	var tint=Color("8a9263" if old else "c9ac66")
	_paint_rng.seed=hash([detail.seed,p])
	var phase=_paint_rng.randf()*TAU
	var outside=10
	var count=[30,30,15,8][tier] if old else [37,37,16,11 if p.y>5.95 else 9][tier]
	var spread=Vector3(1.22,.55,1.12) if old else Vector3(1.17,.97,1.05)
	# Three unequal tufts share a short fork. Keep its tips inside the card
	# silhouettes and overlap the bases to screen sky around woody joints.
	var tips=[p,p+size*(radial(phase)*.69+Vector3.UP*.32),p+size*(radial(phase+2.5)*.56+Vector3.UP*-.08)]
	for j in [1,2]:
		var target:Vector3=tips[j]
		target.x=clampf(target.x,-2.15,1.01) if old else minf(target.x,2.1)
		tips[j]=target
		if tier<=1:
			var k=p.lerp(target,.62)+Vector3.UP*(.125 if j==1 else -.085)
			if old:
				bent_wood([p,k,target],[.025,.012,.004],bark,3)
			else:
				bent_wood([p,k,target],[.031,.017,.006],bark,4 if tier==0 else 3)
	for i in count:
		var group=i%3 if i%5!=0 else 0
		var mid:Vector3=tips[group]
		var d=radial(phase+i*GOLDEN_ANGLE)
		var r=size*float([1.24,.88,.74][group])
		var reach=r*_paint_rng.randf_range(.88,1.23)
		if i>=outside:reach*=.78
		var h=_paint_rng.randf_range(-.43,.09) if i<outside else _paint_rng.randf_range(-.31,.50)
		if old:
			# The old tree carries broad hanging sprays in three value bands.
			h-=.24 if i<outside else .07
		var end=mid+reach*(d+Vector3.UP*h)*spread
		var base=mid-r*d*.33+Vector3.UP*(h*.14+.09)*r
		# Preserve four exact outer strokes and broaden only the infill.
		var length_scale:float=1. if i<4 else [1.,1.,1.24,1.58][tier]
		var angle=_paint_rng.randf_range(-.65,.66)
		if old:angle*=.63
		var across=d.cross(Vector3.UP).rotated((end-base).normalized(),angle)*r*_paint_rng.randf_range(.75,1.04)*length_scale
		# Tuck the outer sprays into the lane along the local eave line.
		var left=-2.43 if old else -5.
		var right=1.14 if old else 2.6
		var fit=1.
		var dx=end.x-mid.x
		for x in [dx+across.x*.5,dx-across.x*.5,base.x-mid.x+.39*across.x,base.x-mid.x-.39*across.x]:
			if absf(x)>.001:fit=minf(fit,((left if x<0. else right)-mid.x)/x)
		end.x=mid.x+dx*fit
		base.x=mid.x+(base.x-mid.x)*fit
		across.x*=fit
		var tile=Vector2(_paint_rng.randi_range(0,3),species)
		var tone=shade(tint,.96+.58*h+.09*float(group==1))
		if old:
			var sky=clampf(.71+.85*h+.27*float(group==1)-.12*float(group==2),.22,.92)
			for uv in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
				surface.set_color(Color(tone,1.-.67*uv.y))
				surface.set_uv((tile+uv)*.25)
				surface.set_uv2(Vector2(4.,sky+.06*uv.y))
				surface.add_vertex(base.lerp(end,uv.y)+across*(.78+.22*uv.y)*(uv.x-.5))
		else:
			_leaf_strip(base,end,across*.78,across,tile,tone,0.,1.,0.,.67)

func _roots(old:bool):
	if tier>=3:return
	for j in (4 if tier==2 else (8 if old else 6)):
		var d=radial(.32+j*GOLDEN_ANGLE)
		var crosswise=d.cross(Vector3.UP)
		var span=(1.29 if old else 1.07)*(.93+.09*cos(j*3.87))
		var a=d*(.21 if old else .145)+Vector3.UP*(1.08 if old else .49)
		var b=d*span*.65+crosswise*.113+Vector3.UP*(.37 if old else .26)
		var c=d*span*.87-crosswise*.074+Vector3.UP*.12
		var e=d*span-Vector3.UP*.076
		var r=.37 if old else .155
		if old:
			var shoulder=d*.53+crosswise*.17+Vector3.UP*.79
			b=d*.82+crosswise*.18+Vector3.UP*.36
			c.y=.065
			_fluted([a,shoulder,b,c,e],[.26,r*.91,r*.73,r*.38,.029],false,[6,4,3][tier])
		else:
			bent_wood([a,b,c,e],[r,r*.68,r*.4,.029],bark,[7,5,3][tier],true,true)

func _burl_cavity():
	var origin=Vector3(.43,.852,.62)
	var n=Vector3(.41,.13,.89).normalized()
	var axis=Vector3.UP.cross(n).normalized()
	var up=n.cross(axis)
	var count:int=[18,14,9][tier]
	var prev:Array[Vector3]=[]
	for i in count+1:
		var angle=TAU*i/count
		var delta=axis*.146*cos(angle)+up*.256*sin(angle)
		delta*=1.+.08*cos(angle*5.)+.068*sin(angle*3.)
		var ring:Array[Vector3]=[origin+delta*1.95-n*.21,origin+delta*1.37+n*.108,
			origin+delta+n*.14,origin+delta*.89+n*.082]
		if i>0:
			mark(Part.TRUNK)
			for j in 3:
				var tint=shade(bark,[1.11,.92,.52][j])
				triangle(prev[j],prev[j+1],ring[j],tint)
				triangle(prev[j+1],ring[j+1],ring[j],tint)
			surface.set_uv2(Vector2(7.,0.))
			triangle(origin+n*.046,prev[3],ring[3],Color("15100c"))
		prev=ring

# Cut two narrow strips out of the actual trunk triangles. An offset
# ring would float over the grooves and clip the ridges at the next tier.
func _cords():
	var points:PackedVector3Array=surface.commit_to_arrays()[Mesh.ARRAY_VERTEX]
	surface.set_uv2(Vector2(6.,0.))
	for row in 2:
		var axis=Vector3(.098-.044*row,1.,-.023+row*.06).normalized()
		var lower=1.46+.157*row
		for i in range(0,points.size(),3):
			var v=PackedVector3Array([points[i],points[i+1],points[i+2]])
			if v[0].y<.62 or v[0].y>2.29:continue
			for limit in 2:
				var clipped=PackedVector3Array()
				for j in v.size():
					var a=v[j-1]
					var b=v[j]
					var x=axis.dot(a)-lower-.054*limit
					var y=axis.dot(b)-lower-.054*limit
					if signf(x)*signf(y)<0.:clipped.append(a.lerp(b,x/(x-y)))
					if (y<=0. if limit else y>=0.):clipped.append(b)
				v=clipped
			for j in v.size():
				v[j]+=(v[j]-Vector3(.09,v[j].y,.02)).normalized()*.009
			for j in range(2,v.size()):
				triangle(v[0],v[j-1],v[j],Color.RED)

func _streamers():
	surface.set_uv2(Vector2(6.,0.))
	for row in 3:
		var p=Vector3(-.97-row*.13,2.95+row*.031,.16+row*.046)
		var w=Vector3(.021,-.017,.015)
		for j in 5:
			var q=p+Vector3(-.084-.024*row-.048*j+.029*sin(j+row),-.205+.036*j+.024*row+.063*cos(j+2.3*row),.15*sin(j+row))
			triangle(p-w,p+w,q+w,Color.RED)
			triangle(p-w,q+w,q-w,Color.RED)
			p=q

func _litter():
	surface.set_uv2(Vector2(8.,0.))
	for j in 48:
		var a=j*GOLDEN_ANGLE
		var p=radial(a)*(.43+1.19*shape.randf())+Vector3.UP*(.126+.006*shape.randf())
		var dir=radial(shape.randf()*TAU)
		var crosswise=dir.cross(Vector3.UP)
		var r=shape.randf_range(.044,.097)
		var tint=shade(Color("b6964f"),shape.randf_range(.62,1.))
		var tip=p+dir*r+Vector3.UP*.008
		triangle(p,tip,p+dir*r*.69+crosswise*r*.65,tint)
		triangle(p,tip-crosswise*r*.037,p+dir*r*.61-crosswise*r*.66,tint)
