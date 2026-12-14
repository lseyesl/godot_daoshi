extends Node3D
## Assemble the occupied street blocks; the walk-in inn is authored separately.
const PLAN = preload("res://terrain/plan.gd")
const FIELD = preload("res://terrain/terraces.gd")
const LAMP = preload("res://scenes/parts/lantern.tscn")
const TREE = preload("res://addons/procedural_trees/tree_generator.gd")
var batches := {}
var blocks := {}
var rng := RandomNumberGenerator.new()
var field := FIELD.new()

func tree(p,kind,s):
	var m=MeshInstance3D.new()
	m.mesh=TREE.new().build(kind,rng.randi(),103)
	add_child(m)
	m.position=p
	m.scale=Vector3.ONE*s

func stamp(mesh:Mesh,tr:Transform3D):
	var k=Vector3i(floori(tr.origin.x/24),mesh.get_instance_id(),floori(tr.origin.z/24))
	if not batches.has(k):batches[k]=[mesh,[]]
	batches[k][1].append(tr)

func finish():
	for entry in batches.values():
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=entry[0]
		mm.instance_count=entry[1].size()
		for i in mm.instance_count:mm.set_instance_transform(i,entry[1][i])
		var draw=MultiMeshInstance3D.new()
		draw.multimesh=mm
		add_child(draw)
	batches.clear()

func block(pos,size,tint,yaw=0.,hit=false):
	if not blocks.has(tint):
		var mesh=BoxMesh.new()
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(tint)
		mesh.material=mat
		blocks[tint]=mesh
	stamp(blocks[tint],Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),pos))
	if hit:collider(pos,size,yaw)

func collider(pos,size,yaw):
	var body=StaticBody3D.new()
	var shape=BoxShape3D.new()
	shape.size=size
	var child=CollisionShape3D.new()
	child.shape=shape
	body.add_child(child)
	add_child(body)
	body.position=pos
	body.rotation.y=yaw

func lantern(p):
	var lamp=LAMP.instantiate()
	add_child(lamp)
	lamp.position=p
	var light=OmniLight3D.new()
	add_child(light)
	light.position=p-Vector3.UP*.25
	light.light_color=Color("ffa457")
	light.light_energy=.92
	light.omni_range=4.8
	light.shadow_enabled=false
