extends Node3D
# Standalone sightline blockout. All coordinates in Godot world metres.
var road := PackedVector3Array()
var river := PackedVector3Array()
var widths := PackedFloat32Array()
var chain := PackedFloat32Array()
var stops := {}
var camera := Camera3D.new()
var progress := 0.0
var yaw := 0.0
var pitch := 0.0
var hint := Label.new()
var rng := RandomNumberGenerator.new()
var shots := ["C","D","I"]
var focuses := [Vector3(78.5,10,-57),Vector3(80,12,-57),Vector3(103.5,24,-57)]
var cache := {}
var ground_noise := FastNoiseLite.new()

func _ready():
	rng.seed=624
	ground_noise.frequency=.09
	var file=FileAccess.open("res://route.csv",FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var a=file.get_csv_line()
		if a.size()<6: continue
		var p=Vector3(float(a[2]),float(a[3]),float(a[4]))
		if not road.is_empty(): progress+=flat(road[-1]).distance_to(flat(p))
		chain.append(progress)
		if a[0]!="": stops[a[0]]=progress
		road.append(p)
		widths.append(float(a[5]))
	for a in JSON.parse_string(FileAccess.get_file_as_string("res://stream.json")):
		river.append(Vector3(a[1],a[2],a[3]))
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("afc6c9")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b6c8dc")
	env.ambient_light_energy=.63
	env.fog_enabled=true
	env.fog_density=.012
	env.fog_light_color=Color("89a6ae")
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-47,-47,0)
	sun.light_color=Color("fff0ce")
	sun.shadow_enabled=true
	add_child(sun)
	camera.environment=env
	camera.fov=60
	add_child(camera)
	terrain()
	channel()
	deck()
	grove()
	add_child(hint)
	hint.position=Vector2(22,20)
	hint.add_theme_font_size_override("font_size",19)
	hint.add_theme_color_override("font_outline_color",Color.BLACK)
	hint.add_theme_constant_override("outline_size",6)
	jump(0)

func flat(p):return Vector2(p.x,p.z)

# Signed distance to bank, surface elevation and reach ID.
func nearest(p,curve,trail):
	var best=Vector3(10000,0,0)
	for i in range(1,curve.size()):
		var a=flat(curve[i-1])
		var v=flat(curve[i])-a
		var f=clampf((p-a).dot(v)/v.length_squared(),0,1)
		var w=lerpf(widths[i-1],widths[i],f)*.5 if trail else 2.1
		var dist=p.distance_to(a+v*f)-w
		if dist<best.x:best=Vector3(dist,lerpf(curve[i-1].y,curve[i].y,f),i)
	return best

func elevation(x,z):
	var p=Vector2(x,z)
	var r=nearest(p,road,true)
	var w=nearest(p,river,false)
	var n=ground_noise.get_noise_2d(x,z)
	var h=.31*(x-34)+maxf(0.,-z-61)*1.45+6*n
	if z< -43:
		var shelf=3+.1*(x-63)+10*smoothstep(77,80,x)+14*smoothstep(102,105,x)
		h=lerpf(h,shelf+maxf(0.,-z-60)*1.5+4*n,smoothstep(43,54,-z))
	if x>99 and z> -51 and z< -3:h=31.8
	h=lerpf(r.y-.31,h,smoothstep(.35,6,r.x))
	h=lerpf(w.y-.65,h,smoothstep(.35,3.4,w.x))
	return h

func terrain():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var prev=[]
	for z in range(-85,11):
		var row=[]
		for x in range(10,146):
			var p=Vector3(x,elevation(x,z),z)
			if x>10 and z> -85:
				var j=row.size()
				var steep=absf(p.y-prev[j].y)+absf(p.y-row[-1].y)
				st.set_color(Color("776e62") if steep>1.1 else Color("647057"))
				for v in [row[-1],prev[j-1],p,p,prev[j-1],prev[j]]:st.add_vertex(v)
			row.append(p)
		prev=row
	st.generate_normals()
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	put(st.commit(),Vector3.ZERO,true)

func put(mesh,p,solid):
	var obj=MeshInstance3D.new()
	obj.mesh=mesh
	obj.position=p
	add_child(obj)
	if solid:obj.create_trimesh_collision()
	return obj

func box(p,size,color,angle=0.,solid=true):
	var mesh=BoxMesh.new()
	mesh.size=size
	if not cache.has(color):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(color)
		cache[color]=m
	mesh.material=cache[color]
	var obj=put(mesh,p,false)
	obj.rotation.y=angle
	if solid:obj.create_trimesh_collision()
	return obj

func span(a,b,w,h,col,solid=true):
	var obj=box((a+b)*.5,Vector3(w,h,a.distance_to(b)+.08),col,0.,false)
	obj.look_at(b)
	if solid:obj.create_trimesh_collision()
	return obj

func channel():
	var curtain=ShaderMaterial.new()
	curtain.shader=preload("res://curtain.gdshader")
	for i in range(1,river.size()):
		var a=river[i-1]
		var b=river[i]
		var fall=i==3 or i==6
		var sheet=span(a,b,4.2,.16,"b2e2e4" if fall else "377c80",false)
		if not fall:continue
		sheet.material_override=curtain
		box(b,Vector3(6,.23,6),"498b90",0.,false)
		for j in 17:
			var offset=Vector3(-.14,0,(j-8)*.23)
			span(a+offset,a.lerp(b,rng.randf_range(.48,1.))+offset,.13,.08,"e4f9f4",false).material_override=curtain
			box(b+Vector3(rng.randf_range(-1.,0.),.16,offset.z),Vector3(.85,rng.randf_range(.15,.46),.43),"d1efed",j,false)
		for side in [-1,1]:
			for j in 5:
				var u=a.lerp(b,j*.18)
				box(u+Vector3(.7,-2.,side*3.25),Vector3(2.4,4.5,1.85),"67645f",rng.randf_range(-.2,.2))

func deck():
	for i in range(1,road.size()):
		var a=road[i-1]
		var b=road[i]
		var w=(widths[i-1]+widths[i])*.5
		var n=ceili(a.distance_to(b)/.72)
		for j in n:
			var p=a.lerp(b,float(j)/n)
			var q=a.lerp(b,float(j+1)/n)
			span(p-Vector3.UP*.115,q-Vector3.UP*.115,w,.22,["a89579","91836d","837968"][j%3],false)
		span(a-Vector3.UP*.16,b-Vector3.UP*.16,w-.08,.18,"625647")
		box(b-Vector3.UP*.14,Vector3(w,.24,w),"96866f")
	for id in ["D","I","H"]:
		var p=at(stops[id])
		box(p-Vector3.UP*.27,Vector3(5,.5,5),"64584d")
		if id=="I":continue
		for dx in [-2,2]:
			for dz in [-2,2]:
				box(p+Vector3(dx,1.75,dz),Vector3(.22,3.5,.22),"593d31")
		for j in 5:
			var size=6.-j*.86
			box(p+Vector3(0,3.5+j*.22,0),Vector3(size,.24,size),"283539")
	for x in [95,96,97]:
		box(Vector3(x,23.43,-53.25),Vector3(.1,.86,.1),"493c35")
	box(Vector3(96,23.9,-53.25),Vector3(3.2,.1,.12),"493c35")
	box(Vector3(129,31.6,-27),Vector3(58,.75,46),"83786a")
	for z in [-49,-5]:box(Vector3(129,33.4,z),Vector3(58,3,.6),"a49780")

func grove():
	for i in 240:
		var x=rng.randf_range(30,128)
		var z=rng.randf_range(-79,-7)
		var pos=Vector2(x,z)
		if x>98 and z> -52 or nearest(pos,road,true).x<1 or nearest(pos,river,false).x<1:continue
		var p=Vector3(x,elevation(x,z),z)
		var h=rng.randf_range(3.,8.)
		if x>61 and x<88 and z< -44 and z> -61:continue
		if x>92 and z< -49 and z> -62:continue
		box(p+Vector3.UP*h*.5,Vector3(.29,h,.29),"443a33")
		for j in 3:
			var w=(.55-.11*j)*h
			box(p+Vector3.UP*h*(.61+.21*j),Vector3(w,.26*h,w),"26463c",i+j)
	for i in 95:
		var x=rng.randf_range(47,57)
		var z=rng.randf_range(-46,-29)
		if nearest(Vector2(x,z),road,true).x<.28:continue
		var p=Vector3(x,elevation(x,z),z)
		var h=rng.randf_range(5.,10.)
		box(p+Vector3.UP*(h*.5-.4),Vector3(.14,h,.14),"405732",i)
		box(p+Vector3.UP*(h-.5),Vector3(1.7,.9,1.9),"385639",i)

func at(d):
	for i in range(1,chain.size()):
		if d<=chain[i]:return road[i-1].lerp(road[i],inverse_lerp(chain[i-1],chain[i],d))
	return road[-1]

func eye_position():
	var u=1.-smoothstep(.1,3.,absf(progress-stops["I"]))
	var pavilion=1.-smoothstep(.1,3.,absf(progress-stops["D"]))
	camera.fov=60.+32.*u+12.*pavilion
	var offset=Vector3(1.42,0,-1.23)*u-Vector3(0,0,.92)*(1.-smoothstep(.1,3.,absf(progress-stops["C"])))
	return at(progress)+Vector3.UP*1.65+offset+Vector3(1.,0,-.75)*pavilion

func jump(idx):
	progress=stops[shots[idx]]
	camera.position=eye_position()
	camera.look_at(focuses[idx])
	pitch=camera.rotation.x
	yaw=camera.rotation.y
	update_view()

func update_view():
	camera.position=eye_position()
	camera.rotation=Vector3(pitch,yaw,0)
	hint.text="W/S  %.1f / %.1f m     |     RMB  Look      1  Bamboo     2  Pavilion     3  Upper falls     Home  Start"%[progress,chain[-1]]

func _input(e):
	if e is InputEventKey and e.pressed:
		if e.keycode in [KEY_1,KEY_2,KEY_3]:jump(e.keycode-KEY_1)
		if e.keycode==KEY_HOME:
			progress=0.
			yaw=-PI*.5
			pitch=0.
			update_view()
	if e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		yaw-=e.relative.x*.004
		pitch=clampf(pitch-e.relative.y*.004,-1.4,1.4)
		update_view()

func _process(dt):
	var v=int(Input.is_key_pressed(KEY_W))-int(Input.is_key_pressed(KEY_S))
	if v:
		progress=clampf(progress+v*dt*4.,0,chain[-1])
		update_view()
