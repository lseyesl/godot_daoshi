extends RefCounted
const Detail = preload("res://addons/procedural_trees/detailed_tree.gd")
const LOD = preload("res://addons/procedural_trees/tree_lod.gd")

const Brush = preload("brush_tree.gd")

static func profile():
	var paint=LOD.Paint.new()
	paint.brush_atlas=Brush.ATLAS
	paint.edge_density=.36
	paint.edge_scale=.72
	paint.wind_strength=.8
	return paint

static func build(kind:int, tree_seed:int, pigment:int):
	var builder := Brush.new()
	builder.tag_parts = true
	var mesh := builder.build(kind,tree_seed,pigment)
	mesh.surface_set_material(0,profile().material(kind))
	mesh.set_meta("tree_recipe",[kind,tree_seed,pigment])
	return mesh

static func ridge(tree_seed:int,pigment_seed:int,compact:=false)->ArrayMesh:
	var builder=Brush.new()
	builder.tag_parts=true
	builder.compact_ridge=compact
	var mesh=builder.build(Detail.Species.PINE,tree_seed,pigment_seed,true)
	var mat=ShaderMaterial.new()
	mat.shader=preload("ridge_brush.gdshader")
	mat.set_shader_parameter("atlas",Brush.ATLAS)
	mesh.surface_set_material(0,mat)
	return mesh

const Sites=preload("masters/studies/placements.gd")
const Catalog=preload("masters/catalog.gd")

# The locust recipe marks bare trees. Only the old street landmark wears cords.
static func assign(tree:MeshInstance3D,kind:int,tree_seed:int,pigment:int):
	if kind==Detail.Species.LOCUST:
		tree.mesh=build(kind,tree_seed,pigment)
	else:
		tree.set_meta("master_kind",kind)
		tree.mesh=Sites.levels(kind)[0]

class TownGrove extends Catalog:
	func _init():
		distances = [8., 14., 31.]
		margin = 2.

	func levels_for(tree:MeshInstance3D)->Array[ArrayMesh]:
		return Sites.levels(tree.get_meta("master_kind"))

	func _show_level(tree: MeshInstance3D, mesh: ArrayMesh, level: int):
		if not Sites.legacy and tree.has_meta("level"):
			var fade=tree.get_node("TreeHandoff")
			# Manual captures and camera cuts jump directly to a settled view.
			if get_parent().is_processing() and absi(level-tree.get_meta("level"))==1:
				fade.begin(levels_for(tree),tree.get_meta("level"),level)
				tree.set_meta("level",level)
				return
			fade.finish()
		super._show_level(tree,mesh,level)

	func _distance(tree: MeshInstance3D, eye: Vector3) -> float:
		# Always use the same wind-padded envelope, even after swapping meshes.
		var near_mesh: ArrayMesh = levels_for(tree)[0]
		var bounds := tree.global_transform * near_mesh.custom_aabb
		# Even narrow alley trees must cover the old 8–9 m switch at eye height.
		bounds = bounds.merge(AABB(tree.global_position - Vector3(2,0,2), Vector3(4,2,4)))
		return eye.distance_to(eye.clamp(bounds.position, bounds.end))

class TownLOD extends LOD:
	var grove=TownGrove.new()

	func _ready():
		add_child(grove)
		grove.set_process(false)

	func update_view(eye:Vector3):
		grove.update_view(eye)
		super.update_view(eye)

	func strength(value:float):
		grove.strength(value)
		super.strength(value)

static func install(host:Node) -> TownLOD:
	var manager=TownLOD.new()
	manager.name="TreeLOD"
	manager.profile=profile()
	host.add_child(manager)
	for node in host.find_children("*","MeshInstance3D",true,false):
		if not node.mesh or not node.visible:continue
		if not node.has_meta("master_kind") and not node.mesh.has_meta("tree_recipe"):continue
		if node.get_surface_override_material(0):continue
		var mat=node.material_override
		if mat and not (mat is ShaderMaterial and mat.shader==preload("res://addons/vegetation_wind/wind.gdshader")):continue
		if node.has_meta("master_kind"):
			node.material_override=null
			Sites.apply(node)
			manager.grove.track(node,node.get_meta("master_kind"))
		else:
			var key:Array=node.mesh.get_meta("tree_recipe")
			var simple=Detail.new()
			simple.reduce_detail=true
			manager.register(node,key[0],simple.build(key[0],key[1],key[2],true))
	return manager
