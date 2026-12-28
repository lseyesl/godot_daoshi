extends "../specimen.gd"
## Two site-specific branch drawings in metres. The northern ginkgo opens
## towards the square. The scholar tree follows the axis of the narrow lane.
const SQUARE := Basis(Vector3(-.883,0,.469),Vector3.UP,Vector3(-.469,0,-.883))

func grow():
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
		elif p.y>3.:
			p.x-=.32*sin((p.y-3.)*2.7)*smoothstep(3.,4.,p.y)
		points.append(p)
		radii.append(row[3] if main else row[3]*lerpf(1.,.54,smoothstep(.025,.22,row[3])*.42))
	var sides:int=[14,10,7,5][tier] if main else [7,5,4,3][tier]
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
	var tip=_line([
		[0,-.28,0,1.03],[.02,.16,0,.97],[.13,.72,-.03,.76],
		[.17,1.16,0,.726],[.07,1.63,.03,.673],[-.17,2.21,.06,.62],
		[-.41,2.64,.12,.537],[-.43,3.07,.06,.415],[-.2,3.54,-.07,.36],
		[-.31,3.93,-.21,.331],[-.76,4.37,-.41,.268],[-.94,4.83,-.61,.205],
		[-.87,5.29,-.52,.168],[-.42,5.75,-.48,.114],[-.36,6.14,-.25,.07],
		[.02,6.43,-.39,.024]],true)
	if tier<3:_cords()
	_roots(true)
	if tier<3:
		_burl_cavity()
		_streamers()
	_bouquet(tip,.84)
	# A split arm and a dead spur, seen from the shop to the south.
	_line([[-.17,2.21,.06,.31],[.28,2.61,.32,.244],[.74,2.91,.53,.171],
		[1.,3.27,.69,.057]])
	if tier<2:
		_line([[.74,2.91,.53,.104],[.72,3.16,.68,.048],[.77,3.38,.82,.009]])
		_line([[.74,2.91,.53,.095],[.91,3.04,.47,.057],[1.14,3.42,.55,.01]])
	_bough([[-.41,2.64,.12,.245],[-1.03,2.81,.07,.17],[-1.49,3.16,.14,.133],[-1.85,3.23,.42,.098],[-2.,3.67,.47,.032]],.62)
	_bough([[-1.49,3.16,.14,.117],[-1.72,3.47,-.12,.111],[-1.96,3.77,-.28,.092],[-1.84,4.08,-.43,.071],[-1.67,4.42,-.71,.037]],.85)
	_bough([[-.2,3.54,-.07,.24],[-.91,3.84,.17,.164],[-1.29,4.31,.78,.134],[-1.59,4.38,1.19,.078],[-1.77,4.26,1.53,.021]],.94)
	_bough([[-1.29,4.31,.78,.09],[-1.43,4.9,1.03,.036],[-1.23,5.1,1.32,.019]],.78)
	_bough([[-.31,3.93,-.21,.185],[.12,4.24,.19,.15],[.65,4.53,.44,.106],[.49,4.73,.86,.053],[.42,4.68,1.19,.02]],.74)
	_bough([[.65,4.53,.44,.088],[.77,4.14,.82,.048],[.68,4.14,1.24,.015]],.53)
	_bough([[-.94,4.83,-.61,.153],[-1.38,5.23,-.67,.102],[-1.72,5.3,-1.19,.061],[-1.9,5.64,-1.77,.02]],.96)
	_bough([[-.87,5.29,-.52,.122],[-1.27,5.85,-.42,.087],[-1.31,6.15,.34,.034]],1.04)
	_bough([[-.42,5.75,-.48,.087],[.13,5.84,.17,.063],[.44,6.14,1.12,.023]],.64)
	# Depth along the lane supplies mass while the east-facing eaves stay clear.
	_bough([[-.43,3.07,.06,.235],[-.45,3.47,-.72,.195],[.19,3.85,-1.6,.13],[.56,3.73,-2.04,.067],[.81,4.08,-2.94,.013]],.77)
	_bough([[.19,3.85,-1.6,.11],[-.19,4.34,-2.18,.08],[-.08,4.57,-3.39,.025]],1.04)
	_bough([[-.76,4.37,-.41,.144],[-1.01,4.64,-1.44,.093],[-1.31,4.46,-2.89,.063],[-1.75,4.55,-3.35,.022]],1.)
	_bough([[-.94,4.83,-.61,.108],[-.62,5.51,-1.65,.082],[-.79,5.83,-2.48,.032]],1.23)
	_bough([[-.2,3.54,-.07,.161],[-.51,3.76,.89,.133],[-.33,4.14,1.76,.08],[-1.09,4.06,2.68,.023]],.85)
	_bough([[-.76,4.37,-.41,.158],[-.37,4.72,.81,.127],[-.42,5.07,1.56,.09],[-.53,5.1,1.86,.026]],.87)

	_bough([[-1.03,2.81,.07,.127],[-1.47,2.87,.58,.083],[-1.78,3.16,.96,.058],[-1.9,3.12,1.39,.012]],.64)
	_bough([[-.31,3.93,-.21,.153],[.16,3.95,-.59,.093],[.59,3.76,-.81,.041],[.87,3.41,-.72,.013]],.76)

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
	var count=[37,37,20,20 if p.y>5.95 else 10][tier]
	var spread=Vector3(1.19,.78,1.14) if old else Vector3(1.17,.97,1.05)
	# Three unequal tufts share a short fork. Keep its tips inside the card
	# silhouettes and overlap the bases to screen sky around woody joints.
	var tips=[p,p+size*(radial(phase)*.69+Vector3.UP*.32),p+size*(radial(phase+2.5)*.56+Vector3.UP*-.08)]
	for j in [1,2]:
		var target:Vector3=tips[j]
		target.x=clampf(target.x,-2.15,1.01) if old else minf(target.x,2.1)
		tips[j]=target
		if tier<=1:
			var k=p.lerp(target,.62)+Vector3.UP*(.125 if j==1 else -.085)
			bent_wood([p,k,target],[.031,.017,.006],bark,4 if tier==0 else 3)
	for i in count:
		var group=i%3 if i%5!=0 else 0
		var mid:Vector3=tips[group]
		var d=radial(phase+i*GOLDEN_ANGLE)
		var r=size*float([1.24,.88,.74][group])
		var reach=r*_paint_rng.randf_range(.88,1.23)
		if i>=outside:reach*=.78
		var h=_paint_rng.randf_range(-.43,.09) if i<outside else _paint_rng.randf_range(-.31,.50)
		var end=mid+reach*(d+Vector3.UP*h)*spread
		var base=mid-r*d*.33+Vector3.UP*(h*.14+.09)*r
		var length_scale:float=[1.,1.,1.18,1.44][tier]
		var angle=_paint_rng.randf_range(-.65,.66)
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
		_leaf_strip(base,end,across*.78,across,tile,tone,0.,1.,0.,.67)

func _roots(old:bool):
	if tier>=3:return
	for j in (8 if old else 6):
		var d=radial(.32+j*GOLDEN_ANGLE)
		var crosswise=d.cross(Vector3.UP)
		var span=(1.29 if old else 1.07)*(.93+.09*cos(j*3.87))
		var a=d*(.21 if old else .145)+Vector3.UP*(1.08 if old else .49)
		var b=d*span*.65+crosswise*.113+Vector3.UP*(.37 if old else .26)
		var c=d*span*.87-crosswise*.074+Vector3.UP*.12
		var e=d*span-Vector3.UP*.076
		var r=.37 if old else .155
		bent_wood([a,b,c,e],[r,r*.68,r*.4,.029],bark,[7,5,3][tier],true,true)

func _burl_cavity():
	var origin=Vector3(.47,.852,.62)
	var n=Vector3(.41,.13,.89).normalized()
	var axis=Vector3.UP.cross(n).normalized()
	var up=n.cross(axis)
	var count:int=[18,14,9][tier]
	var prev:Array[Vector3]=[]
	for i in count+1:
		var angle=TAU*i/count
		var delta=axis*.184*cos(angle)+up*.30*sin(angle)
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
		var p=Vector3(-1.1-row*.13,2.89+row*.088,.13)
		var w=Vector3(.016,-.014,.012)
		for j in 5:
			var q=p+Vector3(-.054-.024*row-.039*j+.029*sin(j+row),-.205+.036*j+.024*row+.063*cos(j+2.3*row),.15*sin(j+row))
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
