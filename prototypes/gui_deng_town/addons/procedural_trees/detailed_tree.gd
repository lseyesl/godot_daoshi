@tool
extends "tree_generator.gd"
## Species-specific silhouettes for the static detail style. Ornament draws never steer growth.
var detail := RandomNumberGenerator.new()
var landmark := false
var trunk_guide:Curve3D
var branch_guide:Curve3D
var branch_index := 0
var guide_mix := 1.

func guided(curve:Curve3D, root:Vector3, original:Vector3, t:float) -> Vector3:
	if not curve or curve.point_count<2 or curve.get_baked_length()<.01: return original
	var delta := curve.sample_baked(curve.get_baked_length()*t,true)-curve.get_point_position(0)
	return original.lerp(root+delta,clampf(guide_mix,0.,1.))

## Optional UV2.x provenance, set before the first vertex of each part.
var tag_parts := false
enum Part { TRUNK, BRANCH, LEAF }

func mark(part:Part):
	if tag_parts:
		surface.set_uv2(Vector2(float(part),0.))


func build(kind: int, tree_seed: int, colour_seed := 0, distant := false) -> ArrayMesh:
	detail.seed = hash([tree_seed, 731])
	return super.build(kind, tree_seed, colour_seed, distant)

func limb(a: Vector3, b: Vector3, r: float, tip: float, sides: int, tint: Color) -> void:
	mark(Part.TRUNK if r >= .6 else Part.BRANCH)
	super.limb(a,b,r,tip,sides,tint)
	if simple or reduce_detail or omit_tuft:
		return
	var axis := (b-a).normalized()
	if r < .095:
		return
	# Raised, tapering bark plates. Endpoints lie on the same two polygon edges.
	var u := axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else Vector3.FORWARD).normalized()
	var v := axis.cross(u)
	for i in sides:
		var angle := TAU*i/sides
		var normal := u*cos(angle)+v*sin(angle)
		var side := axis.cross(normal)
		var t := detail.randf_range(.25,.73)
		var radius := lerpf(r,tip,t)
		var foot := a+normal*r
		var head := b+normal*tip
		var mid := foot.lerp(head,t)
		var relief := detail.randf_range(.05,.11) if landmark else detail.randf_range(.09,.22)
		var peak := mid+normal*radius*relief+side*.07*radius
		var moss := mid.y < 1.5 and detail.randf()<.42
		var plate := tint.lerp(Color("77804b"),.52) if moss else shade(tint,1.24)
		for signum in [-1.,1.]:
			var edge := mid+(side*float(signum)-normal*.28)*radius*.24
			var tone := plate if signum>0 else shade(tint,.65)
			triangle(foot,edge,peak,tone)
			triangle(peak,edge,head,shade(tone,.86))
		if landmark and .2<r and r<.7:
			var start := foot.lerp(head,.15)
			var end := foot.lerp(head,.82)
			var lip := mid+side*radius*.31
			triangle(start,peak,lip,shade(tint,.53))
			triangle(peak,end,lip,shade(tint,.71))

func _crown_faces(p: Vector3, high: Vector3, low: Vector3, rim: Array[Vector3], tint: Color) -> void:
	mark(Part.LEAF)
	if landmark:
		_pad(p,(high.y-p.y)*1.53,tint)
		return
	if species!=Species.PINE:
		super._crown_faces(p,high,low,rim,tint)
		return
	var rise := high.y-p.y
	var cap := p.lerp(high,.67)+(rim[0]-p)*.29
	var base := p.lerp(low,.78)
	var warm := tint.lerp(Color("99ac65"),.15)
	for i in rim.size():
		var a := rim[i]
		var b := rim[(i+1)%rim.size()]
		var light := shade(warm,pigment.randf_range(.93,1.22))
		var dark := shade(tint,pigment.randf_range(.62,.86))
		if i%2==1:
			var lobe := p.lerp(a.lerp(b,.5),1.36)-Vector3.UP*rise*.26
			triangle(cap,a,lobe,light)
			triangle(cap,lobe,b,tint)
			triangle(base,lobe,a,dark)
			triangle(base,b,lobe,dark)
		else:
			triangle(cap,a,b,light)
			triangle(base,b,a,dark)

# Transport a common ring across each bend so no open cylinders meet at elbows.
func bent_wood(path: Array[Vector3], radii: Array[float], tint: Color, sides: int, moss := false, root_part := false) -> void:
	mark(Part.TRUNK if root_part else Part.BRANCH)
	var previous: Array[Vector3] = []
	var u := (path[1]-path[0]).normalized().cross(Vector3.UP)
	if u.length_squared()<.001: u=Vector3.RIGHT
	for i in path.size():
		var p := path[i]
		var axis := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		u = u.slide(axis).normalized()
		var v := axis.cross(u)
		var ring: Array[Vector3] = []
		for k in sides:
			var a := TAU*k/sides+.18*i
			var normal := u*cos(a)+v*sin(a)
			ring.append(p+normal*radii[i]*(1.08 if k%2 else .95))
		if i>0:
			for k in sides:
				var j := (k+1)%sides
				var tone := shade(tint,pigment.randf_range(.74,1.24))
				if moss and ring[k].y>p.y and k%3!=1:
					tone = tone.lerp(Color("596236"),.48)
				triangle(previous[k],ring[k],previous[j],tone)
				triangle(previous[j],ring[k],ring[j],shade(tone,.91))
				if i==path.size()-1: triangle(p,ring[j],ring[k],tone)
		previous=ring

func buttress(start: Vector3, dir: Vector3, length: float, width: float, tint: Color, turn: float) -> void:
	var lateral := dir.cross(Vector3.UP)*turn*length
	var ridge := start*.54+dir*length*.37+lateral*.16
	var knee := dir*length*.68-lateral*.15+Vector3.UP*width*.61
	var toe := dir*length-Vector3.UP*.11
	bent_wood([start,ridge,knee,toe],[width,width*.68,width*.29,.025],tint,7,true,true)
	if not reduce_detail:
		var end := toe*.82+lateral*.37
		bent_wood([ridge,knee*.88+lateral*.21,end],[width*.42,width*.22,.018],tint,4,false,true)

# Reference silhouettes in a six-unit design space. Rotate the entire habit
# per seed, then vary each branch without changing the root or the palette.
var facing: float
var height_scale: float
var reach: float

func grow() -> void:
	if simple:
		super.grow()
		return
	facing = shape.randf()*TAU
	height_scale = shape.randf_range(.85,1.1)
	reach = shape.randf_range(.85,1.06)
	var width: float = [.44,.76,.37,.34][species]
	bark = bark.lerp(Color(["743e29","594333","84715a","624734"][species]),.72)
	leaf = leaf.lerp(Color(["39522e","654729","727c34","e2971c"][species]),.69)
	var side := radial(facing)
	var trunk: Array[Vector3] = []
	var path: PackedVector2Array
	match species:
		Species.PINE:
			path = PackedVector2Array([Vector2(0,0),Vector2(-.66,.96),Vector2(-.46,1.66),Vector2(1.07,2.4),Vector2(1.32,3.1),Vector2(-.12,3.92),Vector2(-.28,4.53),Vector2(.42,5.03),Vector2(.29,5.64)])
		Species.LOCUST:
			path = PackedVector2Array([Vector2(0,0),Vector2(-.17,.98),Vector2(.07,1.95)])
		Species.WILLOW:
			path = PackedVector2Array([Vector2(0,0),Vector2(.15,.94),Vector2(.95,1.88),Vector2(1.15,2.76),Vector2(.96,3.52),Vector2(1.64,4.42),Vector2(1.85,5.35)])
		Species.GINKGO:
			for i in 10: path.append(Vector2(shape.randf_range(-.11,.11),i*.64))
	for point in path:
		var offset := side*point.x*reach+radial(facing+1.57)*sin(point.y*1.6)*.23
		trunk.append(offset+Vector3.UP*point.y*height_scale)
	# Keep the first collar fixed so the buttresses and hollow stay seated.
	if trunk_guide and guide_mix>0.:
		for i in range(2,trunk.size()):
			var t := (path[i].y-path[1].y)/(path[-1].y-path[1].y)
			var candidate := guided(trunk_guide,trunk[1],trunk[i],t)
			candidate.y = trunk[i].y
			trunk[i] = candidate
	var foot := trunk[1]*.68
	for i in 7:
		var direction := radial(facing+i*TAU/7-PI/14)
		var spread := shape.randf_range(2.85,4.05)*width
		if species==Species.LOCUST: spread *= 1.02
		buttress(foot,direction,spread,width*.66,bark,sin(i*2.4+.9))
	_spine(trunk,width)
	if species==Species.LOCUST:
		_hollow(width)
		for i in 2:
			var angle := facing+(.11 if i==0 else 3.18)
			var start := trunk[2]
			var dir := radial(angle)
			var bend := start+dir*reach*.92+Vector3.UP*(1.13 if i==0 else .6)
			var elbow := bend+dir*reach*.86+Vector3.UP*(.19 if i==0 else .08)
			var wrist := elbow+dir*.24+Vector3.UP*.79
			if i==branch_index and branch_guide and guide_mix>0. and branch_guide.get_baked_length()>.01:
				bend = guided(branch_guide,start,bend,.33)
				elbow = guided(branch_guide,start,elbow,.67)
				wrist = guided(branch_guide,start,wrist,1.)
			bent_wood([start,bend,elbow,wrist],[width*.83,width*.53,width*.4,width*.26],bark,8)
			_fork(wrist,angle+PI*.7,1.21*reach,width*.34,4)
			_fork(wrist,angle-.17,1.13*reach,width*.29,3)
			_fork(bend,angle+1.56,1.04*reach,width*.31,3)
			var low := elbow+dir*.8-Vector3.UP*.16
			bent_wood([elbow,low,low+dir*.45+Vector3.UP*.33],[width*.27,.105,.059],bark,6)
			_fork(low+dir*.45+Vector3.UP*.33,angle-.34,.79*reach,.076,2)
			_fork(low,angle+.64,.65*reach,.072,2)
		return
	var branch := 0
	for i in range(2,trunk.size()):
		var top := i==trunk.size()-1
		var t := float(i)/(trunk.size()-1)
		var pine := species==Species.PINE
		var willow := species==Species.WILLOW
		var extent := (2.68 if pine else 3.17)*reach
		if species==Species.GINKGO: extent *= 1.22-t
		if willow: extent *= 1.07-.58*t
		var branches := 1 if top else (2 if pine else 3)
		for j in branches:
			var angle := facing+GOLDEN_ANGLE*i+TAU*j/branches+shape.randf_range(-.36,.36)
			if pine:
				angle = facing+PI*j+sin(i*1.73)*.69+shape.randf_range(-.27,.27)
			var dir := radial(angle)
			var length := .2 if top else extent*shape.randf_range(.72,1.08)
			if pine and not top:
				length = maxf(.81,length*(1.17-.45*t)-dir.dot(side)*path[i].x*.72)
			var joint := trunk[i]
			var bend := joint+dir*length*.49+Vector3.UP*shape.randf_range(.17,.52)
			var end := bend+radial(angle+shape.randf_range(-.54,.54))*length*.54
			end.y += shape.randf_range(.34,.72) if willow else shape.randf_range(-.12,.21)
			var r := width*(.51-.35*t) if not top else .055
			var knuckle := joint.lerp(bend,.51)+Vector3.DOWN*r*.86
			if branch==branch_index and branch_guide and guide_mix>0. and branch_guide.get_baked_length()>.01:
				knuckle = guided(branch_guide,joint,knuckle,.24)
				bend = guided(branch_guide,joint,bend,.52)
				end = guided(branch_guide,joint,end,1.)
				if bend.distance_to(joint)>.01:
					dir = (bend-joint).normalized()
					angle = atan2(dir.z,dir.x)
			branch += 1
			bent_wood([joint,knuckle,bend,end],[r,r*.82,r*.62,.028],bark,5)
			var size := (1.04 if pine else .73)*shape.randf_range(.82,1.19)
			if species==Species.GINKGO: size *= 1.26-.48*t
			var tone := shade(leaf,pigment.randf_range(.76,1.1)+.1*t)
			_pad(end,size,tone)
			if willow: _curtain(end,size,dir)
			if not top:
				var tip := bend+radial(angle+1.13)*length*.39+Vector3.UP*.29
				limb(bend,tip,r*.46,.015,4,bark)
				_pad(tip,size*.73,shade(tone,.94))
				if pine:
					limb(bend,bend+dir*.47-Vector3.UP*.14,r*.34,0,4,bark)

# Interlocking bark rings share positions through the sharp turns of the trunk.
func _spine(points: Array[Vector3], width: float) -> void:
	mark(Part.TRUNK)
	var prev: Array[Vector3] = []
	var count := 12
	var axis := radial(facing+PI*.5)
	for i in range(-1,points.size()):
		var p := points[maxi(i,0)]
		if i<0: p.y = -.36
		var tangent := (points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
		if i<=0: tangent=Vector3.UP
		var across := tangent.cross(axis).normalized()
		var t := float(i)/(points.size()-1)
		var r := width*lerpf(1.1,.76 if species==Species.LOCUST else .13,t)
		var ring: Array[Vector3] = []
		for k in count:
			var a := TAU*k/count+i*.19
			ring.append(p+(axis*cos(a)+across*sin(a))*r*(1.08 if k%2 else .93))
		if i>=0:
			for k in count:
				var j := (k+1)%count
				var color := shade(bark,pigment.randf_range(.94,1.32) if k%2 else pigment.randf_range(.64,.91))
				triangle(prev[k],ring[k],prev[j],color)
				triangle(prev[j],ring[k],ring[j],shade(color,.93))
				if i==points.size()-1: triangle(p,ring[j],ring[k],color)
		prev=ring

func _hollow(width: float) -> void:
	mark(Part.TRUNK)
	var front := radial(facing+PI*.5)
	var right := radial(facing)
	var center := front*width*1.32+Vector3.UP*1.19*height_scale-right*.1
	var inner: Array[Vector3]=[]
	var outer: Array[Vector3]=[]
	for i in 14:
		var a := TAU*i/14
		var rim := right*cos(a)*.32+Vector3.UP*sin(a)*.59*height_scale
		inner.append(center+rim*shape.randf_range(.84,1.07)+front*.045)
		outer.append(center+rim*1.39-front*.57)
	for i in 14:
		var j := (i+1)%14
		triangle(center,inner[i],inner[j],shade(bark,.26))
		triangle(inner[i],outer[i],inner[j],shade(bark,1.43))
		triangle(inner[j],outer[i],outer[j],bark)

func _fork(start: Vector3, angle: float, size: float, r: float, level: int) -> void:
	var bend := start+radial(angle)*size*.53+Vector3.UP*size*shape.randf_range(.16,.53)
	var end := bend+radial(angle+shape.randf_range(-1.32,1.32))*size*.25+Vector3.UP*size*.44
	limb(start,bend+(bend-start).normalized()*r*.29,r,r*.64,5,bark)
	limb(bend-(end-bend).normalized()*r*.32,end,r*.77,r*.42 if level>0 else 0.,5,bark)
	if level==0 or (reduce_detail and level==1): return
	_fork(end,angle+shape.randf_range(-.7,.7),size*.73,r*.51,level-1)
	_fork(bend,angle+shape.randf_range(1.32,2.29),size*.69,r*.48,level-1)

# Folded rosettes, each with a dark underside and staggered upper leaf blades.
func _pad(p: Vector3, size: float, tone: Color) -> void:
	mark(Part.LEAF)
	var phase := detail.randf()*TAU
	var fan := species==Species.GINKGO and not landmark
	var pine := species==Species.PINE and not landmark
	var h := size*(.24 if pine else (.27 if fan else .39))
	var peak := p+Vector3.UP*h
	var n := 6 if reduce_detail else (9 if fan else 11)
	for i in n:
		var a := phase+TAU*i/n
		var dir := radial(a)
		var wing := dir.cross(Vector3.UP)*size*(.36 if fan else (.46 if landmark else .31))
		var tip := p+dir*size*detail.randf_range(.75,1.16)+Vector3.UP*h*detail.randf_range(-.62,.28)
		var mid := peak.lerp(tip,.61)
		var edge := mid+wing
		var other := mid-wing
		var light := shade(tone,detail.randf_range(.93,1.31))
		if fan or landmark:
			# Ginkgo fans end in two lobes, scholar leaves have a rounded shoulder.
			var notch := tip.lerp(peak,.17 if fan else .02)
			var left := tip-wing*.65-dir*size*(.04 if fan else .22)
			var right := tip+wing*.65-dir*size*(.04 if fan else .22)
			triangle(peak,other,left,light)
			triangle(peak,left,notch,shade(light,1.08))
			triangle(peak,notch,right,light)
			triangle(peak,right,edge,shade(light,.82))
			triangle(p,other,notch,shade(tone,.7))
			triangle(p,notch,edge,shade(tone,.65))
			if not reduce_detail:
				triangle(peak,other,mid+Vector3.UP*h*.7,light)
				triangle(peak,mid+Vector3.UP*h*.7,edge,shade(light,.88))
			continue
		triangle(p,edge,tip,shade(tone,.71))
		triangle(p,tip,other,shade(tone,.63))
		triangle(peak,edge,tip,light)
		triangle(peak,tip,other,shade(light,.84))
		if reduce_detail: continue
		var bud := mid+Vector3.UP*h*detail.randf_range(.58,1.28)
		var root := p.lerp(peak,.57)
		triangle(root,mid-wing*.6,bud,light)
		triangle(root,bud,mid+wing*.6,shade(light,1.17))
		if pine:
			var needle := tip+Vector3.UP*h*.86
			triangle(mid,edge,needle,light)
			triangle(mid,needle,other,shade(light,.87))

func _curtain(p: Vector3, size: float, dir: Vector3) -> void:
	mark(Part.LEAF)
	for k in (3 if reduce_detail else 5):
		var out := dir.rotated(Vector3.UP,k*GOLDEN_ANGLE)
		var span := out*size
		var a := p
		var drop := minf(p.y-detail.randf_range(.21,1.04),detail.randf_range(2.48,4.49))
		# Shorter curtains on the trunk side keep windows between the outer strands.
		drop *= .79+.21*out.dot(dir)
		var count := 6 if reduce_detail else 9
		for j in count:
			var t := float(j+1)/count
			var b := p+span*(1.38-exp(-t*6)*1.38)-Vector3.UP*drop*t
			var edge := out.cross(Vector3.UP)*.016
			triangle(a-edge,a+edge,b+edge,shade(leaf,.62))
			triangle(a-edge,b+edge,b-edge,shade(leaf,.62))
			var wing := radial(k*1.87+j*.29)*(.21-t*.11)
			var hue := shade(leaf,detail.randf_range(.82,1.32))
			for signum in [-1.,1.]:
				var tip := b+wing*float(signum)-Vector3.UP*(.17 if signum>0 else .08)
				var fold := a.lerp(tip,.54)+out*.13
				triangle(a,fold,tip,hue)
				triangle(a,tip,b,shade(hue,.74))
			a=b
