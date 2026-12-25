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

@export_range(0.,2.,.05) var wind_strength := 0.:
	set(v):
		wind_strength = clampf(v,0.,2.)
		emit_changed()
@export var wind_direction := Vector2(.89,.46):
	set(v):
		wind_direction = v
		emit_changed()

## Runtime control without rebuilding the mesh. Negative clock uses shader TIME.
static func wind(mesh:Mesh, strength:float, clock := -1.):
	for i in mesh.get_surface_count():
		var mat = mesh.surface_get_material(i)
		if mat is ShaderMaterial:
			mat.set_shader_parameter("wind_strength",clampf(strength,0.,2.))
			mat.set_shader_parameter("wind_clock",clock)

func finish(tagged:ArrayMesh, species:int) -> ArrayMesh:
	var body := preload("canopy_field.gd").compute(tagged.surface_get_arrays(0),tagged.get_aabb(),cluster_radius)
	return assemble(body,preload("leaf_edges.gd").compute(body,species,edge_density,edge_scale),species)

var brush_atlas:Texture2D

func material(species:int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("painted.gdshader")
	mat.set_shader_parameter("ink_sprig",preload("ink_sprig.svg"))
	for key in ["bands","shade","middle","light","bark_strength","moss_amount","wind_strength","wind_direction"]:
		mat.set_shader_parameter(key,get(key))
	mat.set_shader_parameter("species",species)
	if brush_atlas: mat.set_shader_parameter("brush_atlas",brush_atlas)
	return mat

func assemble(body:Array,edges:Array,species:int) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,body)
	mesh.surface_set_material(0,material(species))
	preload("leaf_edges.gd").append(mesh,edges)
	mesh.custom_aabb = mesh.get_aabb().grow(.7)
	return mesh
