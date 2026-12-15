extends "res://scripts/landscape_builder.gd"
const RIVER = preload("res://addons/river_water/river.gd")
var channels := []
var curtain := ShaderMaterial.new()
const ROCK = preload("res://addons/procedural_rocks/rock.gd")

@onready var lanterns: Array[OmniLight3D] = [$TrailheadLight, $CreekLight, $LandingLight]
@onready var ambience: Array[AudioStreamPlayer3D] = [$CreekCurrent, $BambooWind]
var steady_energy: Array[float] = []
var flicker_time := 0.0

func _ready() -> void:
	rng.seed=624
	channel()
	ascent()
	grove()
	finish()
	for lantern in lanterns:
		steady_energy.append(lantern.light_energy)
	for sound in ambience:
		var loop := sound.stream.duplicate() as AudioStreamWAV
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
		sound.stream = loop
func update_ambience(listener_position: Vector3) -> void:
	for sound in ambience:
		var within_range := sound.global_position.distance_squared_to(listener_position) < sound.max_distance ** 2.0
		if within_range and not sound.playing:
			sound.play()
		elif not within_range and sound.playing:
			sound.stop()

func _exit_tree() -> void:
	for sound in ambience:
		sound.stop()

func _process(delta: float) -> void:
	flicker_time = fmod(flicker_time + delta, TAU * 100.0)
	for index in lanterns.size():
		var phase := flicker_time + index * 1.47
		var wavering := .05 * sin(phase * 3.2) + .035 * sin(phase * 8.8 + 1.1)
		lanterns[index].light_energy = steady_energy[index] * (1.0 + wavering)

func channel():
	curtain.shader=preload("res://terrain/curtain.gdshader")
	for reach in [[0,2],[3,5],[6,14]]:
		var creek=RIVER.new()
		creek.name="TempleBrook%d"%reach[0]
		creek.curve=Curve3D.new()
		creek.cross_section=0
		creek.width=4.65
		creek.speed=.94
		creek.amplitude=.038
		creek.foam_width=.34
		# Cover the plunge behind the jets, even on the steep upstream bank.
		if reach[0]>0:
			creek.curve.add_point(field.stream[reach[0]]+Vector3.RIGHT*1.15)
		for j in range(reach[0],reach[1]+1):
			creek.curve.add_point(field.stream[j])
		if reach[0]==6:
			creek.mouth_center=Vector2(8,12)
			creek.mouth_radius=4.
		add_child(creek)
		channels.append(creek)
	for i in [3,6]:
		var a=field.stream[i-1]
		var b=field.stream[i]
		cascade(a,b,i==3)
		var roar=$CreekCurrent.duplicate()
		add_child(roar)
		roar.position=b+Vector3.UP*2
		roar.max_distance=40
		roar.pitch_scale=.68
		roar.volume_db=2.
		ambience.append(roar)
		var mist=$CreekDriftingMist.duplicate()
		add_child(mist)
		mist.position=b+Vector3.UP*.47
		mist.scale=Vector3(.65,1,.23)
		var stones=RandomNumberGenerator.new()
		stones.seed=943+i
		var bank=SurfaceTool.new()
		bank.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side in [-1,1]:
			for j in 7:
				var t=j/6.
				var rock=ROCK.build(3,stones.randi(),Vector3(stones.randf_range(2.6,4.6),4.9,stones.randf_range(2.5,4.)),.37)
				var pos=a.lerp(b,t)+Vector3(stones.randf_range(-.6,1.3),-2.25,side*stones.randf_range(3.25,4.05))
				bank.append_from(rock,0,Transform3D(Basis(Vector3.UP,stones.randf_range(-2.,-1.)),pos))
			for j in 5:
				var rock=ROCK.build(1,stones.randi(),Vector3(1.7,1.45,1.95),.52)
				bank.append_from(rock,0,Transform3D(Basis(Vector3.UP,j),b+Vector3(-j*.95,-.12,side*(2.6+.32*sin(j)))))

		# These unique stones share a vertex-colour material; one bound per waterfall.
		var material=StandardMaterial3D.new()
		material.vertex_color_use_as_albedo=true
		material.roughness=.94
		bank.set_material(material)
		var bank_mesh=MeshInstance3D.new()
		bank_mesh.name="FallBank%d"%i
		bank_mesh.mesh=bank.commit()
		add_child(bank_mesh)

# Split at the lip, then spread into overlapping ballistic streams over the pool.
func cascade(a:Vector3,b:Vector3,upper:bool):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(curtain)
	var jets=[[-1.94,.58,.78],[-1.13,1.05,.94],[.12,1.68,1.12],[1.68,.88,.83]]
	if not upper:jets=[[-1.58,1.32,1.03],[-.26,1.5,1.22],[1.02,.81,.88],[1.96,.55,1.05]]
	for k in jets.size():
		var jet=jets[k]
		var previous=[]
		for j in 29:
			var t=j/28.
			var row=[]
			for h in 10:
				var u=h/9.
				var v=(u-.5)*jet[1]
				var p=a
				p.x+=.19-(a.x-b.x)*t*(jet[2]+.08*sin(7.*v+k))-.14*sin(12.*v+4.*k+t*5.)
				p.y+=.026-(a.y-b.y+.25)*t*t
				p.z+=jet[0]*(1.+.17*t*t)+v*(1.+.58*t*t)+.08*sin(k+t*7.)
				row.append([p,Vector2(u,t)])
				if j>0 and h>0:
					for pt in [previous[h-1],previous[h],row[h],previous[h-1],row[h],row[h-1]]:
						st.set_uv(pt[1])
						st.set_uv2(Vector2(k*8.1,0))
						st.add_vertex(pt[0])
			previous=row
	var pool=b+Vector3(-.73,.086,0)
	for v in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		st.set_uv(v)
		st.set_uv2(Vector2(0,1))
		st.add_vertex(pool+Vector3((v.x-.5)*4.8,0,(v.y-.5)*6.7))
	var sheet=MeshInstance3D.new()
	sheet.mesh=st.commit()
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	var spray=CPUParticles3D.new()
	spray.amount=215
	spray.lifetime=.84
	spray.preprocess=1.
	spray.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents=Vector3(.64,.05,2.38)
	spray.direction=Vector3(-.4,1,0)
	spray.spread=46.
	spray.initial_velocity_min=2.6
	spray.initial_velocity_max=5.4
	spray.scale_amount_min=.018
	spray.scale_amount_max=.09
	var drop=SphereMesh.new()
	drop.radial_segments=5
	drop.rings=2
	var white=StandardMaterial3D.new()
	white.albedo_color=Color("daeeeb")
	drop.material=white
	spray.mesh=drop
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)
	spray.position=pool

# A shared cross-section at each turn prevents vertical seams between ramps.
func trail_collision(centers):
	var road=PackedVector3Array()
	var widths=PackedFloat32Array()
	for i in centers.size():
		var p=centers[i]
		var platform=i in [PLAN.STOPS.D,PLAN.STOPS.I,PLAN.STOPS.G]
		if platform:
			road.append(p+((centers[i-1]-p)*Vector3(1,0,1)).normalized()*3.3)
			widths.append(field.widths[i])
		road.append(p)
		widths.append(field.widths[i])
		if platform:
			road.append(p+((centers[i+1]-p)*Vector3(1,0,1)).normalized()*3.)
			widths.append(field.widths[i])
	var faces=PackedVector3Array()
	var prev_l:Vector3
	var prev_r:Vector3
	for i in road.size():
		var incoming=road[i]-road[maxi(i-1,0)]
		var outgoing=road[mini(i+1,road.size()-1)]-road[i]
		var across=(incoming.normalized()+outgoing.normalized()).cross(Vector3.UP).normalized()
		if i==road.size()-3:across=across*.55
		var delta=across*widths[i]*.5
		var left=road[i]-delta
		var right=road[i]+delta
		if i>0:
			faces.append_array([prev_l,prev_r,left,prev_r,right,left])
		prev_l=left
		prev_r=right
	var body=StaticBody3D.new()
	var shape=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(faces)
	var child=CollisionShape3D.new()
	child.shape=shape
	body.add_child(child)
	add_child(body)

func ascent():
	var mason=preload("res://terrain/stone/steps.gd").new()
	var road=field.trail.duplicate()
	# The existing temple apron projects 2.5 m west of the gate.
	road[-1]=Vector3(97.35,32,-27)
	trail_collision(road)
	for i in range(1,road.size()):
		var a=road[i-1]
		var b=road[i]
		if i in [PLAN.STOPS.D,PLAN.STOPS.I,PLAN.STOPS.G]: b+=((a-b)*Vector3(1,0,1)).normalized()*3.3
		if i-1 in [PLAN.STOPS.D,PLAN.STOPS.I,PLAN.STOPS.G]: a+=((b-a)*Vector3(1,0,1)).normalized()*3.
		var w=(field.widths[i-1]+field.widths[i])*.5
		var dir=(b-a).normalized()
		var side=dir.cross(Vector3.UP).normalized()
		var yaw=atan2(dir.x,dir.z)
		var count=maxi(ceili((b.y-a.y)/.159),ceili(a.distance_to(b)/.59))
		var wood=i in [3,10,13]
		var depth=field.flat(a).distance_to(field.flat(b))/count
		for j in count:
			var p=a.lerp(b,(j+.5)/count)
			if not wood:
				mason.row(self,p,w,depth,yaw,true)
				if i==road.size()-1 and (j%5==0 or j==count-1):
					for s in [-1,1]:
						var pillar=p+side*s*(w*.5-.11)
						block(pillar+Vector3.UP*.39,Vector3(.22,.88,.22),"666961",yaw)
						block(pillar+Vector3.UP*.86,Vector3(.29,.11,.29),"818176",yaw)
						block(pillar+Vector3.UP*.96,Vector3(.18,.11,.18),"70736b",yaw)
						var span=mini(5,count-1-j)
						if span>0:
							var reach=(b-a)*span/count
							var rail=BoxMesh.new()
							rail.material=blocks["666961"].material
							rail.size=Vector3(.14,.16,reach.length())
							stamp(rail,Transform3D(Basis.looking_at(dir),pillar+reach*.5+Vector3.UP*.65))
				continue
			block(p-Vector3.UP*.16,Vector3(w,.32,depth+.025),["725039","614734"][j%2],yaw)
			if j%4==0:
				for s in [-1,1]:
					block(p+side*s*(w*.5-.13)-Vector3.UP*3.,Vector3(.18,7.6,.18),"463426",yaw)
		if wood:
			for s in [-1,1]:
				var beam=BoxMesh.new()
				beam.size=Vector3(.12,.12,a.distance_to(b))
				beam.material=blocks["463426"].material
				stamp(beam,Transform3D(Basis.looking_at(dir),(a+b)*.5+side*s*(w*.5-.13)+Vector3.UP*.78))
		if i<road.size()-1 and i not in [PLAN.STOPS.D,PLAN.STOPS.I,PLAN.STOPS.G]:
			for row in 5:
				mason.row(self,b+Vector3(0,-.058,(row-2)*w*.2),w,w*.2,0,false)
		if i in [4,6,8,10,12,15,16]:
			var post=b+side*(w*.5+.05)
			block(post,Vector3(.14,4.4,.14),"463426")
			lantern(post+Vector3.UP*1.84-side*.26)
	for key in ["I","D","G"]:
		var p=road[PLAN.STOPS[key]]
		if key=="G":
			for row in 12:
				mason.row(self,p+Vector3((row-5.5)*.55,-.015,0),5.,.55,PI*.5,false)
		else:
			for row in 20:
				block(p+Vector3(0,-.29,(row-9.5)*.33),Vector3(6.6,.55,.323),["675039","79593e"][row%2])
		collider(p-Vector3.UP*.18,Vector3(6.6,.32,5. if key=="G" else 6.6),0.)
		if key=="G":continue
		for dx in [-2,2]:
			for dz in [-2,2]:
				block(p+Vector3(dx,-4,dz),Vector3(.3,8,.3),"4a3931")
				if key=="D":block(p+Vector3(dx,1.7,dz),Vector3(.23,3.4,.23),"673829",0,true)
		if key=="D":
			lantern(p+Vector3(-1.65,2.65,-1.67))
			var roof=preload("res://scenes/parts/pavilion_roof_3m.tscn").instantiate()
			add_child(roof)
			roof.scale=Vector3(1.54,1.25,1.54)
			roof.position=p+Vector3.UP*3.26-roof.scale*roof.get_node("Visual").get_aabb().get_center()*Vector3(1,0,1)
		else:
			block(p+Vector3(0,.83,-3.18),Vector3(6.5,.12,.12),"533824")
			for dx in [-3,0,3]:block(p+Vector3(dx,.4,-3.18),Vector3(.14,.86,.14),"533824")
	# Temple plinth and apron at the new ground level.
	block(Vector3(129,31.74,-27),Vector3(58,.50,46),"756c5f",0,true)
	for j in 7:
		var p=Vector3(61+j%2*2,0,-29+j*1.31)
		p.y=field.surface(p.x,p.z,0)
		block(p+Vector3.UP*.42,Vector3(.56,1.19,.24),"545653",j*.27)

# Three clustered culms use the same flat-shaded mesh tools as the pine generator.
# Build a small library so that the grove can still batch by cell.
var bamboo := {}

func bamboo_cluster(index:int) -> Mesh:
	if bamboo.has(index):return bamboo[index]
	var shape=TREE.new()
	shape.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	shape.surface.set_smooth_group(-1)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.91
	shape.surface.set_material(mat)
	var random=RandomNumberGenerator.new()
	random.seed=1567+index
	shape.pigment.seed=1903+index
	for stalk in 3:
		var angle=stalk*2.1+random.randf_range(-.5,.5)
		var offset=shape.radial(angle)
		var base=offset*.23-Vector3.UP*.42
		var height=random.randf_range(4.8,7.5)
		var reach=Vector3.UP*height+offset*random.randf_range(.3,1.2)
		shape.limb(base,base+reach,.064,.024,6,Color("485939"))
		for node in range(1,13):
			var f=node/13.
			var joint=base+reach*f
			var radius=lerpf(.073,.031,f)
			shape.limb(joint,joint+reach.normalized()*.037,radius,radius,6,Color("68734b"))
			if node<6:continue
			var direction=shape.radial(angle+node*2.4)
			var twig=direction*random.randf_range(.54,1.25)+Vector3.UP*.45
			shape.limb(joint,joint+twig,.017,.006,4,Color("415036"))
			for leaf in 9:
				var start=joint+twig*(.24+.09*leaf)
				var blade=direction.rotated(Vector3.UP,random.randf_range(.22,1.32)*(-1 if leaf%2 else 1))
				var side=blade.cross(Vector3.UP)*random.randf_range(.036,.069)
				var length=random.randf_range(.3,.71)
				var mid=start+blade*length*.41+Vector3.UP*random.randf_range(.01,.14)
				var tip=start+blade*length-Vector3.UP*random.randf_range(.12,.42)
				var tint=Color(["364f3b","476445","556b43","293f34"][random.randi_range(0,3)])
				shape.triangle(start,mid-side,mid+side,tint)
				shape.triangle(mid-side,tip,mid+side,tint.darkened(.1))
	shape.surface.generate_normals()
	bamboo[index]=shape.surface.commit()
	return bamboo[index]

func grove():
	for i in 400:
		var x=rng.randf_range(36,137)
		var z=rng.randf_range(-66,-8)
		var pos=Vector2(x,z)
		if x>98 and z> -53 or x>43 and z< -43 and z> -62:continue
		if field.nearest(pos,field.trail,true).x<1.4 or field.nearest(pos,field.stream,false).x<1.7:continue
		var p=Vector3(x,field.surface(x,z,0),z)
		if x<56 and z> -43:
			var h=rng.randf_range(5.,9.)
			stamp(bamboo_cluster(i%4),Transform3D(Basis(Vector3.UP,i).scaled_local(Vector3(1,h/7.,1)),p))
		else:
			var id=i%9
			if not pines.has(id):pines[id]=TREE.new().build(TREE.Species.PINE,921+id,212,true)
			var size=rng.randf_range(.73,1.39)
			stamp(pines[id],Transform3D(Basis(Vector3.UP,i).scaled_local(Vector3.ONE*size),p))

var pines := {}
