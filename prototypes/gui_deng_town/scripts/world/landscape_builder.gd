extends Node3D
## Assemble the occupied street blocks; the walk-in inn is authored separately.
const PLAN = preload("res://terrain/plan.gd")
const FIELD = preload("res://terrain/terraces.gd")
const LAMP = preload("res://scenes/parts/props/lantern.tscn")
const TREE = preload("res://addons/procedural_trees/detailed_tree.gd")
var wind=preload("res://addons/vegetation_wind/wind.gd").new()
var batches := {}
var blocks := {}
var rng := RandomNumberGenerator.new()
var field := FIELD.new()

func tree(p,kind,s,seed_value:=-1):
	var m=MeshInstance3D.new()
	if seed_value<0:seed_value=rng.randi()
	preload("res://scripts/world/town_trees.gd").assign(m,kind,seed_value,103)
	if kind!=TREE.Species.LOCUST:
		m.rotation.y=TAU*(seed_value%997)/997.
	add_child(m)
	m.position=p
	m.scale=Vector3.ONE*s
	return m

func stamp(mesh:Mesh,tr:Transform3D,cell_size:=24.0):
	var k=Vector3i(floori(tr.origin.x/cell_size),mesh.get_instance_id(),floori(tr.origin.z/cell_size))
	if not batches.has(k):batches[k]=[mesh,[]]
	batches[k][1].append(tr)

func finish():
	# Wait until all material overrides have been applied. Keep textured blocks separate.
	var box=BoxMesh.new()
	var paint=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	box.material=paint
	var cells={}
	for key in batches.keys():
		var batch=batches[key]
		var mesh=batch[0]
		if not mesh is BoxMesh or mesh not in blocks.values() or not mesh.material.get_meta("plain_block",false):
			continue
		var cell=Vector2i(key.x,key.z)
		if not cells.has(cell):cells[cell]=[box,[],[]]
		cells[cell][1].append_array(batch[1])
		for tr in batch[1]:cells[cell][2].append(mesh.material.albedo_color)
		batches.erase(key)
	for entry in batches.values()+cells.values():
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=entry[0]
		mm.use_colors=entry.size()==3
		mm.instance_count=entry[1].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,entry[1][i])
			if mm.use_colors:mm.set_instance_color(i,entry[2][i])
		var draw=MultiMeshInstance3D.new()
		draw.multimesh=mm
		add_child(draw)
	batches.clear()

func box_for(tint)->BoxMesh:
	if not blocks.has(tint):
		var mesh=BoxMesh.new()
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(tint)
		mat.set_meta("plain_block",true)
		mesh.material=mat
		blocks[tint]=mesh
	return blocks[tint]

func block(pos,size,tint,yaw=0.,hit=false):
	stamp(box_for(tint),Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),pos))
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
	lamp.set_meta("swinging",true)
	light.set_meta("hanger",lamp)
	light.position=p-Vector3.UP*.25
	light.light_color=Color("ffa457")
	light.light_energy=.92
	light.omni_range=4.8
	light.shadow_enabled=false

# Retain slot zero so route blackouts and facade pools still drive independent
# paper materials. Only the rigid, opaque frame shares a single draw.
static func compact_lantern(mesh:ArrayMesh)->ArrayMesh:
	# The painted kit already has paper and one frame. Preserve its native LODs.
	if mesh.get_surface_count()==2:return mesh
	if not mesh.surface_get_material(0).emission_enabled:return mesh
	var frame=mesh.duplicate()
	frame.surface_remove(0)
	var merged=preload("res://addons/environment_materials/weather.gd").compact_kit(frame)
	if merged.get_surface_count()!=1:return mesh
	var lamp=ArrayMesh.new()
	for source in [mesh,merged]:
		lamp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source.surface_get_arrays(0))
		lamp.surface_set_material(lamp.get_surface_count()-1,source.surface_get_material(0))
	return lamp
