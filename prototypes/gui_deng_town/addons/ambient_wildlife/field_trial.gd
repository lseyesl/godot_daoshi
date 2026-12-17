extends SceneTree
## Run without arguments for physics checks. Pass an absolute directory for a 30 fps sequence.
const Habitat=preload("habitat.gd")
var stage=Node3D.new()
var h=Habitat.new()
var output:=""
var ticks:=0
var smallest:=INF
var margin:=INF
var slots=[]
var ready_at:=0
var running:=false
var goals=PackedVector3Array([Vector3(0,0,.84),Vector3(-.22,0,.84),Vector3(.22,0,.84)])
var starts=[Vector3(0,0,-.8),Vector3(-.32,0,-.8),Vector3(.32,0,-.8)]

func box(pos,size,color):
	var mesh=MeshInstance3D.new()
	mesh.mesh=BoxMesh.new()
	mesh.mesh.size=size
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mesh.material_override=mat
	mesh.position=pos
	stage.add_child(mesh)
	return mesh

func _initialize():setup.call_deferred()

func setup():
	var args=OS.get_cmdline_user_args()
	if args:
		output=args[0]
		DirAccess.make_dir_recursive_absolute(output)
	root.add_child(stage)
	physics_frame.connect(step_trial)
	var wall=StaticBody3D.new()
	var collision=CollisionShape3D.new()
	collision.shape=BoxShape3D.new()
	collision.shape.size=Vector3(.52,.32,.4)
	wall.position=Vector3.UP*.16
	wall.add_child(collision)
	stage.add_child(wall)
	box(wall.position,collision.shape.size,"6c4632")
	for x in [-.23,.23]:
		box(Vector3(x,.16,0),Vector3(.046,.333,.414),"9a7148")
	for z in [-.16,-.08,0,.08,.16]:
		box(Vector3(0,.32,z),Vector3(.52,.004,.003),"392d24")
	box(Vector3(0,-.032,0),Vector3(6,.06,6),"485451")
	for goal in goals:
		var grain=box(goal+Vector3.UP*.011,Vector3(.062,.02,.055),"dba04c")
		slots.append(grain)
	var camera=Camera3D.new()
	stage.add_child(camera)
	camera.position=Vector3(2.2,2.84,.94)
	camera.look_at(Vector3.ZERO)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=1.99
	var sun=DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees=Vector3(-54,-29,0)
	sun.shadow_enabled=true
	sun.light_energy=1.16
	h.species="rat"
	h.count=3
	h.hour=21.
	h.seed_value=1452
	h.automatic=false
	h.quiet=true
	if "food_points" in h:h.set("food_points",goals)
	stage.add_child(h)
	for i in 3:h.homes[i]=starts[i]
	h.pose()
	ready_at=Engine.get_physics_frames()+3
	running=true

func _physics_process_tick():
	h.advance(1./60.,Vector3(0,0,5))
	if "motion" in h:
		var m=h.get("motion")
		for i in 3:
			var a=m.agents[i]
			var diff:Vector3=a.pos.abs()-Vector3(.26,0,.2)
			margin=minf(margin,Vector2(maxf(0.,diff.x),maxf(0.,diff.z)).length())
			for j in i:smallest=minf(smallest,a.pos.distance_to(m.agents[j].pos))
			slots[i].visible=m.patches[i].cool<=0.
	ticks+=1


func capture(index):
	root.get_texture().get_image().save_png(output.path_join("%04d.png"%index))


func step_trial():
	if not running or Engine.get_physics_frames()<ready_at:return
	for k in (2 if output!="" else 1):_physics_process_tick()
	if output!="":RenderingServer.frame_post_draw.connect(capture.bind(ticks/2-1),CONNECT_ONE_SHOT)
	if ticks>=600:
		running=false
		var failed=false
		if "motion" in h:
			var m=h.get("motion")
			print("meals ",m.meals," detours ",m.detours," yields ",m.yields," minimum pair ",smallest," obstacle gap ",margin)
			for a in m.agents:print(a.pos)
			failed=m.meals<3 or m.detours==0 or m.yields==0 or margin<m.radius-.003 or smallest<2.*m.radius-.005
		await process_frame
		await process_frame
		stage.free()
		quit(int(failed))
