extends RefCounted
## Shared by all material families in a single scene. No global shader state.
const SHADER=preload("surface.gdshader")
const WOOD=[preload("res://addons/material_library/textures/rough_wood.jpg"),preload("res://addons/material_library/textures/rough_wood_nor_gl.jpg"),preload("res://addons/material_library/textures/rough_wood_rough.jpg")]
const ROCK=[preload("res://addons/material_library/textures/mossy_stone_wall.jpg"),preload("res://addons/material_library/textures/mossy_stone_wall_nor_gl.jpg"),preload("res://addons/material_library/textures/mossy_stone_wall_rough.jpg")]
const FLAGS=[preload("res://addons/material_library/textures/cobblestone_floor_08.jpg"),preload("res://addons/material_library/textures/cobblestone_floor_08_nor_gl.jpg"),preload("res://addons/material_library/textures/cobblestone_floor_08_rough.jpg")]
const PRESETS=[Vector4(.1,.05,.15,.1),Vector4(.45,.35,.45,.5),Vector4(.85,.70,.65,.80)]
var bounds:Vector4
var selected:=1
var materials: Dictionary={}
var mask: ImageTexture
var part_paths: Dictionary={}
var surface_count:=0
var mode:=0
var previous_night:=-1.

func _init(image:Image, area:Vector4):
	bounds=area
	mask=ImageTexture.create_from_image(image)

func apply_settings(mat:ShaderMaterial):
	mat.set_shader_parameter("condition",PRESETS[selected])
	mat.set_shader_parameter("fade",[.05,.30,.65][selected])
	mat.set_shader_parameter("night",maxf(0.,previous_night))

func street_plaster(exposed:bool):
	var key=7 if exposed else 6
	if not materials.has(key):
		var wall=material(0).duplicate()
		wall.set_shader_parameter("street_wall",true)
		wall.set_shader_parameter("metres",3.8 if exposed else 3.1)
		if exposed:wall.set_shader_parameter("diffuse_tex",preload("res://addons/material_library/textures/damaged_plaster.jpg"))
		materials[key]=wall
	return materials[key]

func material(family:int)->ShaderMaterial:
	if materials.has(family):return materials[family]
	var mat=ShaderMaterial.new()
	mat.shader=SHADER
	var maps=[WOOD,WOOD,ROCK,[],FLAGS,[]][family]
	if family==0:
		mat.set_shader_parameter("diffuse_tex",preload("res://addons/material_library/textures/rough_plaster_brick_04.jpg"))
		mat.set_shader_parameter("detail_tex",preload("res://addons/material_library/textures/rough_plaster_brick_04_nor_gl.jpg"))
		mat.set_shader_parameter("exposed_brick",preload("res://addons/material_library/textures/damaged_plaster.jpg"))
	elif not maps.is_empty():
		mat.set_shader_parameter("diffuse_tex",maps[0])
		mat.set_shader_parameter("detail_tex",maps[1])
		mat.set_shader_parameter("rough_tex",maps[2])
	mat.set_shader_parameter("metres",[3.1,1.72,2.2,3.,2.65,1.][family])
	mat.set_shader_parameter("family",family)
	mat.set_shader_parameter("zones",mask)
	mat.set_shader_parameter("bounds",bounds)
	apply_settings(mat)
	mat.set_shader_parameter("mode",mode)
	materials[family]=mat
	return mat

func preset(index:int):
	selected=index
	for mat in materials.values():apply_settings(mat)

func lighting(day:float):
	var night=1.-day
	if is_equal_approx(night,previous_night):return
	previous_night=night
	for mat in materials.values():mat.set_shader_parameter("night",night)

func debug(value:int):
	mode=value
	for mat in materials.values():mat.set_shader_parameter("mode",value)

# Batch only fixed architectural parts. Each triangle keeps its part ID in UV2.
# The kit uses material tint and does not have lightmap UVs. Gameplay nodes stay live.
func build_inn(root:Node3D):
	var groups={}
	var sources=[]
	for visual in root.find_children("Visual","MeshInstance3D",true,false):
		if not visual.visible or visual.mesh==null:continue
		var parent:Node=visual
		while parent and parent!=root and not parent.get_meta("story_dynamic",false):
			parent=parent.get_parent()
		if parent!=root:continue
		var id=part_paths.size()+1
		part_paths[id]=str(root.get_path_to(visual))
		var tr=root.global_transform.affine_inverse()*visual.global_transform
		var normal_basis=tr.basis.inverse().transposed()
		for s in visual.mesh.get_surface_count():
			var mat=visual.mesh.surface_get_material(s)
			var kind=mat.resource_name.get_slice("_",0)
			var family={"lime":0,"wood":1,"timber":1,"stone":2,"tile":3,"glass":5}.get(kind,1)
			if not groups.has(family):
				var st=SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				st.set_material(material(family))
				groups[family]=st
			var builder=groups[family]
			var data=visual.mesh.surface_get_arrays(s)
			var vertices=data[Mesh.ARRAY_VERTEX]
			var indices=data[Mesh.ARRAY_INDEX]
			var normals=data[Mesh.ARRAY_NORMAL]
			for i in (range(vertices.size()) if indices==null else indices):
				builder.set_normal((normal_basis*normals[i]).normalized())
				builder.set_color(mat.albedo_color)
				builder.set_uv2(Vector2(id,0))
				builder.add_vertex(tr*vertices[i])
			surface_count+=1
		if visual.get_parent().get_meta("module_id","")=="roof_slope_3m":
			append_tile_ends(groups[3],tr,id)
		sources.append(visual)
	for family in groups:
		var item=MeshInstance3D.new()
		item.name="InnSurface%d"%family
		groups[family].index()
		item.mesh=groups[family].commit()
		root.add_child(item)
	for visual in sources:visual.hide()

# Flatten opaque untextured kit surfaces once per template, before instancing the houses.
# Twelve round ends on each 3 m slope. Join the tile batch and keep the source ID.
static func append_tile_ends(st:SurfaceTool,tr:Transform3D,id:int):
	for j in 12:
		var center=Vector3(.085+j*.25,-.015,3.55)
		var tint=Color("43505a").darkened(.035*((j+id)%4))
		for k in 8:
			var a=Vector3(cos(k*PI/4),sin(k*PI/4),0)
			var b=Vector3(cos((k+1)*PI/4),sin((k+1)*PI/4),0)
			var lip=Vector3.BACK*.052
			var v=a*.082
			var w=b*.082
			for pt in [lip,lip+w,lip+v,v,lip+v,lip+w,v,lip+w,w]:
				st.set_uv2(Vector2(id,0))
				st.set_color(tint if pt!=lip else tint.darkened(.45))
				st.set_normal((tr.basis*(Vector3.BACK if pt==lip else (pt-lip*.5).normalized())).normalized())
				st.add_vertex(tr*(center+pt))

# Only the untextured, flat-colour modular kit can discard UVs and bake tint.
# Preserve two-sided rendering, metal, lamps and any custom surface as authored.
static func compact_kit(mesh:Mesh) -> Mesh:
	if not mesh is ArrayMesh or mesh.get_surface_count()<2 or mesh.get_blend_shape_count():
		return mesh
	var first=mesh.surface_get_material(0)
	for i in mesh.get_surface_count():
		var mat=mesh.surface_get_material(i)
		if not mat is StandardMaterial3D or mat.cull_mode!=BaseMaterial3D.CULL_DISABLED:
			return mesh
		if mat.metallic or mat.roughness!=first.roughness or mat.next_pass or mat.normal_enabled:
			return mesh
		if mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES or mesh.surface_get_format(i)&Mesh.ARRAY_FORMAT_TEX_UV:
			return mesh
	return simplify([[mesh,Transform3D.IDENTITY]],first)[0][0]

static func simplify(parts:Array, prototype:StandardMaterial3D=null)->Array:
	var keep=[]
	var builder=SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint=prototype.duplicate() if prototype else StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	if prototype:
		paint.albedo_color=Color.WHITE
		paint.vertex_color_is_srgb=true
	else:
		paint.roughness=.87
	builder.set_material(paint)
	var used=false
	for pair in parts:
		var mesh=pair[0]
		var tr=pair[1]
		var ok=true
		for s in mesh.get_surface_count():
			var mat=mesh.surface_get_material(s)
			if not mat is StandardMaterial3D or mat.albedo_texture or mat.emission_enabled or mat.transparency or mat.vertex_color_use_as_albedo:
				ok=false
		if not ok:
			keep.append(pair)
			continue
		var nb=tr.basis.inverse().transposed()
		for s in mesh.get_surface_count():
			var data=mesh.surface_get_arrays(s)
			var vertices=data[Mesh.ARRAY_VERTEX]
			var indices=data[Mesh.ARRAY_INDEX]
			var normals=data[Mesh.ARRAY_NORMAL]
			var tint=mesh.surface_get_material(s).albedo_color
			for i in (range(vertices.size()) if indices==null else indices):
				builder.set_normal((nb*normals[i]).normalized())
				builder.set_color(tint)
				builder.add_vertex(tr*vertices[i])
			used=true
	if used:
		builder.index()
		keep.append([builder.commit(),Transform3D.IDENTITY])
	return keep
