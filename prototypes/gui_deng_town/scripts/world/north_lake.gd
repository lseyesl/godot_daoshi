extends "res://scripts/world/landscape_builder.gd"
## 回水湖 · 可驾驶乌篷船。 Markers have no prompt, quest or trigger.
const Basin=preload("res://terrain/north_lake.gd")
const Kit=preload("res://scenes/parts/joinery/timber.gd")
const Rock=preload("res://addons/procedural_rocks/rock.gd")
const Library=preload("res://addons/material_library/library.gd")
const PATH=[Vector2(-9,-36),Vector2(-11.7,-39.6),Vector2(-15.71,-40.44),Vector2(-15.65,-44.2),Vector2(-15.69,-48.12),Vector2(-15.26,-55.32),Vector2(-13,-57),Vector2(-13,-59.5)]
var boat_node=preload("lake_boat.gd").new()
var lamp:OmniLight3D
const ANCHORS={
	"Landing":Vector3(-13,.04,-70),
	"ReedCove":Vector3(-7,-.08,-58),
	"Mooring":Vector3(-11.9,.04,-66),
	"LoneTree":Vector3(-5,.25,-85)
}
var paving=BoxMesh.new()
var plank=BoxMesh.new()

func build(valley):
	rng.seed=71843
	paving.material=valley.stone_finish
	plank.material=Library.make(preload("res://addons/material_library/presets/wood_aged.tres"),{"wet":.45,"tint":Color("99816a")})
	paving_path(valley)
	landing()
	sampan()
	banks(valley)
	finish()
	for label in ANCHORS:
		var mark=Marker3D.new()
		mark.name=label
		mark.position=ANCHORS[label]
		add_child(mark)

func paving_path(valley):
	for i in range(6,PATH.size()):
		var a=PATH[i-1]
		var b=PATH[i]
		var dir=(b-a).normalized()
		var count=ceili(a.distance_to(b)/.65)
		for j in count:
			var p=a.lerp(b,(j+.5)/count)
			var center=Vector3(p.x,valley.height(p.x,p.y)-.076,p.y)
			var yaw=atan2(dir.x,dir.y)+rng.randf_range(-.11,.11)
			stamp(paving,Transform3D(Basis(Vector3.UP,yaw).scaled_local(Vector3(rng.randf_range(1.05,1.47),.19,.54)),center))
			if j%3==1:
				var q=p+dir.orthogonal()*rng.randf_range(.82,1.04)
				stamp(paving,Transform3D(Basis(Vector3.UP,yaw+.15).scaled_local(Vector3(.31,.16,.42)),Vector3(q.x,valley.height(q.x,q.y)-.05,q.y)))

func landing():
	# Sloped first planks connect the terrain to the raised landing.
	var slope=Basis(Vector3.RIGHT,.10)
	var start=Vector3(-13,-.101,-58.8)
	stamp(plank,Transform3D(slope.scaled_local(Vector3(2.5,.14,1.5)),start))
	collider(start,Vector3(2.5,.14,1.5),0.)
	get_child(-1).basis=slope
	# Continuous floor collision under the gapped boards.
	collider(Vector3(-13,-.065,-65.25),Vector3(2.55,.21,11.5),0.)
	for i in 46:
		var at=Vector3(-13+rng.randf_range(-.04,.04),-.032,-59.625-i*.25)
		var size=Vector3(rng.randf_range(2.55,2.73),.14,.232)
		stamp(plank,Transform3D(Basis(Vector3.UP,rng.randf_range(-.004,.004)).scaled_local(size),at))
	for s in [-1,1]:
		var x=-13+s*1.17
		block(Vector3(x,-.21,-65.25),Vector3(.2,.25,11.6),"443326")
		var cord=Kit.new()
		for i in 6:
			var z=-60.-i*2.12
			var high=rng.randf_range(.44,.85)
			block(Vector3(x,high*.5-2.25,z),Vector3(.18,4.5+high,.18),"50392c")
			collider(Vector3(x,high*.5,z),Vector3(.18,high,.18),0.)
			for k in 3:
				block(Vector3(x,high-.11-.043*k,z),Vector3(.21,.035,.21),"967952")
			if i<4 and s==-1:
				for j in 8:
					var a=j/8.
					var b=(j+1)/8.
					cord.beam(Vector3(x,.34-.17*sin(PI*a),z-a*2.12),Vector3(x,.34-.17*sin(PI*b),z-b*2.12),.038,.038,"876d4d")
		if s==-1:stamp(cord.finish(),Transform3D.IDENTITY)
	block(Vector3(-14.17,1.34,-64.24),Vector3(.14,2.72,.14),"654630")
	block(Vector3(-13.95,2.6,-64.24),Vector3(.91,.105,.13),"815a39")
	block(Vector3(-13.72,2.50,-64.24),Vector3(.024,.21,.024),"3c2d20")
	var brace=Kit.new()
	brace.beam(Vector3(-14.17,2.24,-64.24),Vector3(-13.92,2.6,-64.24),.067,.062,"513322")
	stamp(brace.finish(),Transform3D.IDENTITY)
	lantern(Vector3(-13.72,2.29,-64.24))
	lamp=get_child(-1)
	lamp.light_energy=1.5
	lamp.omni_range=6.
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=23.
	lamp.distance_fade_length=7.
	var trap=preload("res://scenes/parts/props/prop_bamboo_fish_trap.tscn").instantiate()
	add_child(trap)
	trap.position=Vector3(-13.72,.04,-68.9)
	trap.rotation.y=.28

func sampan():
	var hull = Kit.new()
	# The six metre boat retains the original deck, seat and sculling clearances.
	for s in [-1,1]:
		for i in 24:
			var t=(i-12)/12.
			var u=(i-11)/12.
			var p=Vector3(s*(.85-.67*t*t),.32+.46*pow(t,4),3*t)
			var q=Vector3(s*(.85-.67*u*u),.32+.46*pow(u,4),3*u)
			var c=Vector3(p.x*.67,-.29,p.z)
			var d=Vector3(q.x*.67,-.29,q.z)
			for k in 5:
				var a=p.lerp(c,k*.2)
				var b=q.lerp(d,k*.2)
				hull.quad(a,b,q.lerp(d,k*.2+.2),p.lerp(c,k*.2+.2),["68402a","573321","4d3023","422d24","3d2e28"][k])
				hull.beam(a,b,.027,.021,"35251b")
			hull.beam(p,q,.073,.082,"865938")
			if i%3==0:hull.beam(p,c,.044,.045,"906b47")
			hull.quad(c,d,Vector3(0,-.29,d.z),Vector3(0,-.29,c.z),"36261c")
		hull.box(Vector3(0,.28,s*3),Vector3(.37,1,.08),"50382a")
		hull.box(Vector3(0,.23,s*1.66),Vector3(1.2,.1,.31),"805538")
		for k in [-1,1]:
			hull.box(Vector3(.41*k,.147,s*1.66),Vector3(.082,.14,.26),"463020")
	for i in 20:
		var a=PI*i/20
		var b=PI*(i+1)/20
		var p=Vector3(.82*cos(a),.34+1.02*sin(a),-1.59)
		var q=Vector3(.82*cos(b),.34+1.02*sin(b),-1.59)
		for j in 4:
			var off=Vector3.BACK*(j*.6325)
			var run=Vector3.BACK*.6325
			hull.quad(p+off,q+off,q+off+run,p+off+run,["273336","333d3c","303b3a"][(i+j)%3])
		for j in 5:
			var off=Vector3.BACK*(j*.6325)
			hull.beam(p+off,q+off,.052,.052,"946b43")
	for i in 22:
		var z=(i-10.5)*.25
		hull.box(Vector3(0,.08,z),Vector3(1.34-.122*z*z,.063,.248),["503224","60402d","65432f"][i%3])
	var mesh=hull.finish()
	mesh.surface_get_material(0).cull_mode=BaseMaterial3D.CULL_DISABLED
	var oar=Kit.new()
	var a=Vector3(-.48,.52,-.7)
	var b=Vector3(.58,-.72,1.56)
	oar.beam(a,b,.052,.055,"926d49")
	oar.beam(a.lerp(b,.8),b,.15,.042,"714735")
	for i in 5:
		oar.beam(a.lerp(b,.18+i*.012),a.lerp(b,.19+i*.012),.062,.063,"49321f")
	var rope=Kit.new()
	for i in 14:
		var p=(Vector3(-11.83,.31,-64.24)-boat_node.BERTH).lerp(Vector3(0,.76,3.),i/14.)
		var q=(Vector3(-11.83,.31,-64.24)-boat_node.BERTH).lerp(Vector3(0,.76,3.),(i+1)/14.)
		rope.beam(p-Vector3.UP*.21*sin(PI*i/14.),q-Vector3.UP*.21*sin(PI*(i+1)/14.),.044,.044,"957348" if i%2 else "a48155")
	add_child(boat_node)
	boat_node.setup(mesh,rope.finish(),oar.finish())

func banks(valley):
	var stones=[]
	for i in 5:stones.append(Rock.build(2,rng.randi(),Vector3.ONE,.65))
	var reeds=Kit.new()
	for i in 19:
		var a=Vector3(rng.randf_range(-.44,.44),0,rng.randf_range(-.42,.42))
		var tip=a+Vector3(rng.randf_range(-.24,.24),rng.randf_range(.5,1.45),rng.randf_range(-.22,.22))
		reeds.beam(a,tip,.022,.02,"7c7044")
		if i%3==0:
			var head=tip+Vector3(.052,.23,.03)
			for k in 3:
				var v=Vector3(.043*cos(k*PI/3.),0,.043*sin(k*PI/3.))
				reeds.quad(tip,tip.lerp(head,.41)+v,head,tip.lerp(head,.5)-v,"bbab80")
		for s in [-1,1]:
			var foot=a.lerp(tip,.25)
			var v=Vector3(.036,0,.035*s)
			var end=foot+Vector3(s*.33,.43,.13)
			var bend=foot.lerp(end,.53)+Vector3.UP*.14
			reeds.quad(foot,bend-v,end,bend+v,"66683e" if i%2 else "787640")
	var clump=reeds.finish()
	clump.surface_set_material(0,wind.material("grass"))
	for i in 245:
		var z=rng.randf_range(-102.,-55.)
		var sign_x=-1 if i%2 else 1
		var x=valley.river(z)+sign_x*(Basin.radius(z)+rng.randf_range(-.7,1.4))
		if (absf(x+13)<3.3 and z> -71) or (x> -10 and x< -5 and z> -59):continue
		var h=valley.height(x,z)
		var scale_by=rng.randf_range(.61,1.35)
		var plant=i%4!=0 and h<.2
		var shape=clump if plant else stones[i%5]
		var origin=Vector3(x,h-.14,z)
		stamp(shape,Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3.ONE*scale_by),origin))
	for q in [Vector2(-17.8,-61.45),Vector2(-3,-54),Vector2(-22,-61),Vector2(-32,-77),Vector2(21,-69),Vector2(18,-90)]:
		var pos=Vector3(q.x,valley.height(q.x,q.y)-.16,q.y)
		if pos.y< -.5:continue
		tree(pos,TREE.Species.WILLOW,1.28)
		collider(pos+Vector3.UP,Vector3(.5,2.,.5),0.)
	# A broken ring of pines keeps the raw cut faces behind the shallows.
	var pines=[]
	for i in 4:pines.append(preload("town_trees.gd").ridge(1976+i,103))
	for i in 120:
		var z=rng.randf_range(-103.,-64.)
		var x=valley.river(z)+(1 if i%2 else -1)*(Basin.radius(z)+rng.randf_range(2.6,10.))
		var at=Vector3(x,valley.height(x,z)-.36,z)
		if at.y< -.56 or (z> -68. and x< -5.):continue
		var basis3=Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3.ONE*rng.randf_range(.8,1.75))
		stamp(pines[i%4],Transform3D(basis3,at),40.)
	var island=Vector3(-5.,-1.26,-85.)
	for i in 9:
		var a=i*TAU/9.
		var offset=Vector3(3.*cos(a),rng.randf_range(-.54,.0),2.*sin(a))
		stamp(stones[i%5],Transform3D(Basis.IDENTITY.scaled(Vector3(4.,3.7,3.)),island+offset))
	stamp(stones[0],Transform3D(Basis.IDENTITY.scaled(Vector3(8,4.6,6)),island))
	tree(island+Vector3.UP*1.18,TREE.Species.LOCUST,1.68)
