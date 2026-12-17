@tool
extends Node3D
const Shape=preload("sculpt.gd")
const SPECIES=["crow","sparrow","rat","moth","firefly","frog","fish","dragonfly","bat","spider","snake","cat"]
@export_enum("crow","sparrow","rat","moth","firefly","frog","fish","dragonfly","bat","spider","snake","cat") var species:String="crow"
@export_range(1,64) var count:=3
@export var seed_value:=617
@export_range(.0,12.) var radius:=1.
@export_range(.1,5.) var size_factor:=1.
@export var route:=Vector3(0,0,2)
@export var automatic:=true
@export var preview:=true
@export_range(0.,24.) var hour:=12.
@export_range(0.,1.) var rain:=0.
@export var lit:=true
@export var listener:Node3D
@export_tool_button("Rebuild") var build_button=rebuild
var root:Node3D
var parts:Dictionary={}
var homes:Array[Vector3]=[]
var phases:Array[float]=[]
var elapsed:=0.
var fright:=99.
var reaction:=""
var behavior:=""
var near:=false
var eye:=Vector3.ZERO
var step:=0.
var detail:=0
var actor
var signature:=""

func _ready():
	rebuild()

func config():
	return str([species,count,seed_value,radius,size_factor,route,preview])

func rebuild():
	if is_instance_valid(root):root.free()
	root=Node3D.new()
	root.name="WildlifeRuntime"
	add_child(root,false,Node.INTERNAL_MODE_BACK)
	signature=config()
	parts.clear()
	homes.clear()
	phases.clear()
	actor=null
	elapsed=0.
	fright=99.
	near=false
	if Engine.is_editor_hint() and not preview:return
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	for i in (1 if species=="cat" else count):
		var angle=i*2.39996+rng.randf_range(-.21,.21)
		homes.append(Vector3(cos(angle),0,sin(angle))*radius*sqrt(float(i)/count))
		phases.append(rng.randf_range(0,TAU))
	# BUILD
	if species=="cat":actor=preload("cat.gd").new()
	if species in ["frog","fish","bat","dragonfly","spider","snake"]:actor=preload("bank.gd").new()
	if species in ["rat","moth","firefly"]:actor=preload("small.gd").new()
	if species in ["crow","sparrow"]:actor=preload("birds.gd").new()
	if actor:
		actor.build(self)
	else:
		var marker=Shape.new()
		marker.blob(Vector3.UP*.12,Vector3(.08,.12,.17),"815638")
		part("body",marker)
	pose()

func part(id:String,shape):
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.mesh=shape.finish()
	m.instance_count=homes.size()
	var batch=MultiMeshInstance3D.new()
	batch.multimesh=m
	root.add_child(batch)
	parts[id]=batch

func put(id:String,i:int,tr:Transform3D,p:=Vector3.ZERO,b:=Basis.IDENTITY):
	parts[id].multimesh.set_instance_transform(i,tr*Transform3D(b,p))

func frame(p:Vector3,yaw:=0.,scale_by:=1.)->Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size_factor*scale_by),p)

func pose():
	for i in homes.size():
		if actor:actor.animate(self,i,elapsed,phases[i])
		else:put("body",i,frame(homes[i]))

func advance(dt:float,observer:Vector3):
	step=dt
	eye=to_local(observer)
	elapsed+=dt
	fright+=dt
	if eye.length()<3. and not near:
		fright=0.
		near=true
	if eye.length()>5.:near=false
	pose()

func _process(dt):
	if Engine.is_editor_hint() and signature!=config():rebuild()
	if not automatic or homes.is_empty():return
	var target=listener if is_instance_valid(listener) else get_viewport().get_camera_3d()
	advance(dt,target.global_position if target else to_global(Vector3(0,0,-7)))
