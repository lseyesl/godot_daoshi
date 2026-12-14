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
		creek.cross_section=1
		creek.width=4.65
		creek.speed=.94
		creek.amplitude=.038
		creek.foam_width=.34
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
		var sheet=MeshInstance3D.new()
		var mesh=BoxMesh.new()
		mesh.size=Vector3(4.4,.23,a.distance_to(b)+.34)
		mesh.material=curtain
		sheet.mesh=mesh
		add_child(sheet)
		sheet.position=(a+b)*.5
		sheet.look_at(b)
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
		for j in 26:
			block(b+Vector3(rng.randf_range(-1.1,0.),.07,rng.randf_range(-2.,2.)),Vector3(.73,rng.randf_range(.14,.38),.48),"9ebdb6",j)
		for side in [-1,1]:
			for j in 6:
				var rock=ROCK.build(3,rng.randi(),Vector3(3.3,4.6,2.6),.22)
				var pos=a.lerp(b,j*.17)+Vector3(.6,-2.2,side*3.4)
				stamp(rock,Transform3D(Basis(Vector3.UP,-1.57),pos))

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
	var road=field.trail.duplicate()
	# The existing temple apron projects 2.5 m west of the gate.
	road[-1]=Vector3(97.35,32,-27)
	trail_collision(road)
	for i in range(1,road.size()):
		var a=road[i-1]
		var b=road[i]
		if i in [PLAN.STOPS.D,PLAN.STOPS.I,PLAN.STOPS.G]: b+=((a-b)*Vector3(1,0,1)).normalized()*2.45
		if i-1 in [PLAN.STOPS.D,PLAN.STOPS.I,PLAN.STOPS.G]: a+=((b-a)*Vector3(1,0,1)).normalized()*2.4
		var w=(field.widths[i-1]+field.widths[i])*.5
		var dir=(b-a).normalized()
		var side=dir.cross(Vector3.UP).normalized()
		var yaw=atan2(dir.x,dir.z)
		var count=maxi(ceili((b.y-a.y)/.17),ceili(a.distance_to(b)/.64))
		var wood=i in [3,10,13]
		var depth=field.flat(a).distance_to(field.flat(b))/count
		for j in count:
			var p=a.lerp(b,(j+.5)/count)
			var tint=["726959","817968","655e55"][j%3] if not wood else ["725039","614734"][j%2]
			block(p-Vector3.UP*.16,Vector3(w,.32,depth+.025),tint,yaw)
			if not wood:
				for s in [-1,1]:
					block(p+side*s*(w*.5-.12)-Vector3.UP*.36,Vector3(.27,.8,depth+.035),"534e46",yaw)
			elif j%4==0:
				for s in [-1,1]:
					block(p+side*s*(w*.5-.13)-Vector3.UP*3.,Vector3(.18,7.6,.18),"463426",yaw)
		if wood:
			for s in [-1,1]:
				var beam=BoxMesh.new()
				beam.size=Vector3(.12,.12,a.distance_to(b))
				beam.material=blocks["463426"].material
				stamp(beam,Transform3D(Basis.looking_at(dir),(a+b)*.5+side*s*(w*.5-.13)+Vector3.UP*.78))
		if i<road.size()-1:
			block(b-Vector3.UP*.42,Vector3(w,.8,w),"776e5f")
		if i in [4,6,8,10,12,15,16]:
			var post=b+side*(w*.5+.05)
			block(post,Vector3(.14,4.4,.14),"463426")
			lantern(post+Vector3.UP*1.84-side*.26)
	for key in ["I","D","G"]:
		var p=road[PLAN.STOPS[key]]
		block(p-Vector3.UP*.29,Vector3(5,.55,5),"675039",0,false)
		collider(p-Vector3.UP*.18,Vector3(5,.32,5),0.)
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
			block(p+Vector3(0,.83,-2.34),Vector3(4.8,.12,.12),"533824")
			for dx in [-2,0,2]:block(p+Vector3(dx,.4,-2.34),Vector3(.14,.86,.14),"533824")
	# Temple plinth and apron at the new ground level.
	block(Vector3(129,31.74,-27),Vector3(58,.50,46),"756c5f",0,true)
	for j in 7:
		var p=Vector3(61+j%2*2,0,-29+j*1.31)
		p.y=field.surface(p.x,p.z,0)
		block(p+Vector3.UP*.42,Vector3(.56,1.19,.24),"545653",j*.27)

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
			block(p+Vector3.UP*(h*.5-.35),Vector3(.12,h,.12),"475635",i)
			for j in 4:
				var tip=p+Vector3.UP*(h-1.-j*.91)
				block(tip,Vector3(.18,.1,.18),"273d2a")
				block(tip+Vector3(sin(i+j),0,cos(i+j))*.62,Vector3(.34,.17,1.54),"314c33",i+j)
		else:
			var id=i%9
			if not pines.has(id):pines[id]=TREE.new().build(TREE.Species.PINE,921+id,212,true)
			var size=rng.randf_range(.73,1.39)
			stamp(pines[id],Transform3D(Basis(Vector3.UP,i).scaled_local(Vector3.ONE*size),p))

var pines := {}
