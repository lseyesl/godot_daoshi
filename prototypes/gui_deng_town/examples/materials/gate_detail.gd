extends RefCounted
## Local to the sample. All dimensions in metres from the centre of the threshold.
const ORIGIN := Vector3(2.25,0,20.2)
const RED := Color("663329")
const OAK := Color("483127")
const BASE := Color("444650")
const TILE := Color("454649")
var rng := RandomNumberGenerator.new()
var surfaces := {}
var nodes := {}
var count := 0

func tri(key:String, c:Color, a:Vector3,b:Vector3,d:Vector3):
	if not surfaces.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)
		surfaces[key] = tool
	var tool:SurfaceTool = surfaces[key]
	tool.set_color(c)
	for v in [a,b,d]: tool.add_vertex(v)
	count += 1

func strip(key,c,a,b):
	for i in a.size():
		var j = (i+1)%a.size()
		tri(key,c,a[i],a[j],b[j])
		tri(key,c,a[i],b[j],b[i])

func box(key,p:Vector3,size:Vector3,c:Color,cut:=.016,yaw:=0.):
	var w = size.x*.5
	var h = size.y*.5
	var z = size.z*.5
	var r = minf(cut,minf(w,z)*.46)
	var rot = Basis(Vector3.UP,yaw)
	var profile = [Vector3(-w+r,0,-z),Vector3(w-r,0,-z),Vector3(w,0,-z+r),Vector3(w,0,z-r),
		Vector3(w-r,0,z),Vector3(-w+r,0,z),Vector3(-w,0,z-r),Vector3(-w,0,-z+r)]
	var bottom := []
	var top := []
	for v in profile:
		bottom.append(p+rot*v-Vector3.UP*h)
		top.append(p+rot*v+Vector3.UP*h)
	strip(key,c,bottom,top)
	for i in range(1,7):
		tri(key,c,top[0],top[i],top[i+1])
		tri(key,c,bottom[0],bottom[i+1],bottom[i])

func rod(key,a:Vector3,b:Vector3,r:float,c:Color,sides:=8):
	var axis = (b-a).normalized()
	var u = axis.cross(Vector3.UP if absf(axis.y)<.95 else Vector3.RIGHT).normalized()*r
	var lower := []
	var upper := []
	for j in sides:
		var v = u.rotated(axis,-TAU*j/sides)
		lower.append(a+v)
		upper.append(b+v)
	strip(key,c,lower,upper)
	for j in sides:
		tri(key,c,b,upper[j],upper[(j+1)%sides])
		tri(key,c,a,lower[(j+1)%sides],lower[j])

func roof():
	# Follow the measured profile of the existing roof shell.
	var heights = [.14,.19,.30,.45,.64,.86,1.10]
	for i in range(-15,16):
		var x = i*.206
		var last:Vector3
		for j in 7:
			var t = j/6.
			var v = Vector3(x*(1.-.43*t),4.31+heights[j]+.31*pow(absf(x)/3.1,6.),1.30*(1.-t))
			if j:
				rod("tile",last,v,.048,TILE.lightened(rng.randf_range(.0,.11)),6)
			else:
				rod("tile",v-Vector3.UP*.036,v+Vector3(0,-.036,.105),.079,TILE)
				rod("tile",v+Vector3(0,-.036,.104),v+Vector3(0,-.036,.128),.047,BASE)
				rod("beam",v+Vector3(0,-.20,-.48),v+Vector3(0,-.20,-.04),.064,OAK,6)
			last = v
	for side in [-1,1]:
		var a = Vector3(side*1.46,5.49,0)
		for i in 5:
			var b = a+Vector3(side*.109,.021+i*.013,0)
			rod("tile",a,b,.109-i*.01,TILE)
			rod("tile",a-Vector3.UP*.105,b-Vector3.UP*.105,.112-i*.014,TILE)
			a = b

func gate():
	roof()
	for s in [-1,1]:
		var x = s*2.19
		box("post",Vector3(x,2.15,0),Vector3(.49,2.97,.51),RED,.048)
		for j in 4:
			var w = [.99,.86,.73,.62][j]
			box("base",Vector3(x,.09+j*.208,0),Vector3(w,.193,w+.04),BASE,.07)
			box("base",Vector3(x,.187+j*.208,0),Vector3(w+.035,.04,w+.08),BASE.lightened(.09),.05)
		for j in 3:
			box("beam",Vector3(x,3.59+j*.223,.15+j*.13),Vector3(.68+j*.33,.175,.48+j*.28),RED,.03)
			for k in [-1,1]:
				box("beam",Vector3(x+k*(.24+j*.161),3.71+j*.223,.38+j*.25),Vector3(.18,.129,.29),OAK)
		for h in [.89,3.46]:
			box("beam",Vector3(x,h,0),Vector3(.52,.11,.55),OAK)
			for k in [-1,1]:
				rod("brass",Vector3(x+k*.15,h,.27),Vector3(x+k*.15,h,.3),.031,Color("ad8856"))
		box("beam",Vector3(s*1.22,3.94,.388),Vector3(.075,.92,.07),OAK)
		for j in 3:
			box("post",Vector3(s*(1.34+j*.255),3.96,.16),Vector3(.078,.65,.13),RED)
		# Side walls and overlapping coping.
		box("lime",Vector3(s*4.31,1.29,.19),Vector3(3.81,1.89,.61),Color.WHITE)
		for j in 19:
			var p = Vector3(s*(2.51+j*.20),2.35,.151)
			rod("tile",p,p+Vector3(0,-.185,.43),.108,TILE)
		for j in 6:
			box("base",Vector3(s*(2.74+j*.58),.21,.153),Vector3(.57,.51,.78),BASE,.038)
	for h in [3.503,4.338]:
		box("beam",Vector3(0,h,.386),Vector3(2.49,.061,.06),OAK)
		box("brass",Vector3(0,h,.419),Vector3(2.44,.014,.01),Color("927245"))
	box("beam",Vector3(0,3.46,.07),Vector3(5.28,.15,.39),RED)
	box("beam",Vector3(0,3.37,.07),Vector3(4.42,.054,.41),OAK)

func approach():
	# Stagger joints and break the edges of the flags without moving the walking surface.
	for j in 20:
		var left = -1.59
		while left < 1.56:
			var w = rng.randf_range(.48,.98)
			if left+w>1.27: w = 1.59-left
			box("slab",Vector3(left+w*.5,.020+rng.randf_range(-.004,.004),.19+j*.425),
				Vector3(w-.017,.104,.407),Color("434752").lightened(rng.randf_range(.0,.145)),rng.randf_range(.02,.065),rng.randf_range(-.009,.009))
			left += w
	for i in 8:
		var z = 1.02+i*1.18
		box("base",Vector3(1.91,.13,z),Vector3(.26,.42,1.167),BASE,.03)
		box("base",Vector3(1.91,.44,z),Vector3(.254,.91,.254),BASE,.04)
		box("base",Vector3(1.91,.91,z),Vector3(.313,.11,.313),BASE.lightened(.08),.04)
		box("base",Vector3(1.91,.999,z),Vector3(.21,.08,.21),BASE,.044)
		box("base",Vector3(1.91,.56,z+.59),Vector3(.13,.18,1.18),BASE)
		if i<2: continue
		box("beam",Vector3(-2.53,1.21,z-.55),Vector3(.108,1.98,.112),OAK)
		box("lime",Vector3(-2.74,1.08,z),Vector3(.34,2.23,1.18),Color.WHITE)
		box("base",Vector3(-2.74,.15,z),Vector3(.47,.51,1.17),BASE)
		box("beam",Vector3(-2.74,2.20,z),Vector3(.54,.16,1.19),OAK)
		for j in 6:
			var p = Vector3(-2.95,2.56,z-.5+j*.197)
			rod("tile",p,p+Vector3(.64,-.245,0),.104,TILE)

func landscape():
	for i in 115:
		var x = rng.randf_range(1.62,1.77) if i%2 else -rng.randf_range(1.63,2.41)
		var p = Vector3(x,.05,rng.randf_range(.5,8.3))
		for j in 7:
			var dir = Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
			var t = dir.cross(Vector3.UP)*rng.randf_range(.012,.04)
			var tip = p+dir*rng.randf_range(.04,.24)+Vector3.UP*rng.randf_range(.09,.34)
			tri("leaf",Color("646335").lightened(rng.randf_range(0.,.21)),p-t,p+t,tip)
	for j in 240:
		var p = Vector3(rng.randf_range(-1.64,1.64),.079,rng.randf_range(.4,8.5))
		if absf(p.x)<1.22 and j%6: continue
		var v = Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(.035,.083)
		var t = v.cross(Vector3.UP)*.42+Vector3.UP*.012
		var c = Color("aa7631").darkened(rng.randf_range(0.,.41))
		tri("leaf",c,p-v,p+t,p+v)
		tri("leaf",c.darkened(.14),p-v,p+v,p-t+Vector3.UP*.024)
	for i in 26:
		var p = Vector3(rng.randf_range(2.67,5.83),2.14,.506)
		for j in rng.randi_range(4,15):
			var q = p+Vector3(rng.randf_range(-.05,.05),-.084,.003)
			rod("leaf",p,q,.009,Color("483821"),4)
			var v = Vector3(.095 if j%2 else -.095,-.07,.03)*rng.randf_range(.55,1.3)
			var c = Color("676631").darkened(rng.randf_range(.0,.46))
			tri("leaf",c,p,q,q+v)
			tri("leaf",c.lightened(.08),p,q+v,p+v*.8+Vector3.UP*.024)
			p=q

func build(parent,plants:=false):
	rng.seed = 931
	if plants: landscape()
	else:
		gate()
		approach()
	for key in surfaces:
		var tool:SurfaceTool = surfaces[key]
		tool.generate_normals()
		var model = MeshInstance3D.new()
		model.name = key
		model.mesh = tool.commit()
		parent.add_child(model)
		model.position = ORIGIN
		nodes[key] = model
