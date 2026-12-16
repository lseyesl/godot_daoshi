@tool
extends Resource
## Keep this resource shared when several trees should use the same palette.
@export_range(.18,1.4,.02) var cluster_radius := .42:
	set(v):
		cluster_radius = v
		emit_changed()
@export_range(3,8) var bands := 5:
	set(v):
		bands = v
		emit_changed()
@export var shade := Color("213630"):
	set(v):
		shade = v
		emit_changed()
@export var middle := Color("57724b"):
	set(v):
		middle = v
		emit_changed()
@export var light := Color("adba71"):
	set(v):
		light = v
		emit_changed()

@export_range(0.,1.,.01) var bark_strength := 1.:
	set(v):
		bark_strength = v
		emit_changed()
@export_range(0.,1.,.01) var moss_amount := .72:
	set(v):
		moss_amount = v
		emit_changed()

## Optional near-only secondary surface. Zero keeps the original P4 mesh.
@export_range(0.,1.,.05) var edge_density := 0.:
	set(v):
		edge_density = clampf(v,0.,1.)
		emit_changed()
@export_range(.45,1.4,.05) var edge_scale := 1.:
	set(v):
		edge_scale = clampf(v,.45,1.4)
		emit_changed()

func finish(tagged:ArrayMesh, species:int) -> ArrayMesh:
	var mesh := preload("canopy_field.gd").bake(tagged,cluster_radius)
	var mat := ShaderMaterial.new()
	mat.shader = preload("painted.gdshader")
	for key in ["bands","shade","middle","light","bark_strength","moss_amount"]:
		mat.set_shader_parameter(key,get(key))
	mat.set_shader_parameter("species",species)
	mesh.surface_set_material(0,mat)
	preload("leaf_edges.gd").append(mesh,species,edge_density,edge_scale)
	return mesh
