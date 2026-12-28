extends RefCounted
## Cache geometry only. Materials, story nodes, lights and physics belong to the live town.
const Prop=preload("res://addons/story_runtime/prop.gd")

static func save_shape(mesh:ArrayMesh,path:String)->bool:
	var shape:=mesh.duplicate() as ArrayMesh
	shape.surface_set_material(0,null)
	return ResourceSaver.save(shape,path,ResourceSaver.FLAG_COMPRESS)==OK

static func load_shape(path:String)->ArrayMesh:
	if not ResourceLoader.exists(path,"ArrayMesh"):return null
	# A second scene can be alive during load/restore. Never paint the cached
	# resource with another world's moisture mask or temple lighting.
	var shape:=ResourceLoader.load(path,"ArrayMesh",ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
	return shape if shape and shape.get_surface_count()==1 else null

static func bake(host,folder:String)->Dictionary:
	var root:Node3D=host.get_node("Town/Architecture")
	var inverse:=root.global_transform.affine_inverse()
	var inn:={"paths":host.weather.part_paths.duplicate(),"parts":[],"shapes":{},"surfaces":host.weather.surface_count}
	for id in inn.paths:
		var visual:MeshInstance3D=root.get_node(inn.paths[id])
		inn.parts.append([visual.mesh.resource_path,inverse*visual.global_transform])
	for surface in root.find_children("InnSurface*","MeshInstance3D",false,false):
		var family:=int(String(surface.name).trim_prefix("InnSurface"))
		var path:=folder.path_join("inn_%d.res"%family)
		if not save_shape(surface.mesh,path):return {}
		inn.shapes[family]=path
	var cells:Dictionary=host.get_meta("bake_cells",{})
	var shapes:Dictionary={}
	for key in cells:
		var id:String=cells[key].id
		if shapes.has(id):continue
		var multi:MultiMesh=host.get_node("StaticVisualBatches/"+key).multimesh
		var path:=folder.path_join(id+".res")
		if not save_shape(multi.mesh,path):return {}
		shapes[id]=path
	if cells.is_empty() or inn.shapes.is_empty():return {}
	return {"inn":inn,"cells":cells,"shapes":shapes}

# Validate the complete source set before touching the scene. Edits to the
# authored kit and additions/removals must keep using the ordinary builder.
static func install_inn(root:Node3D,weather,inn:Dictionary)->bool:
	if inn.is_empty():return false
	var inverse:=root.global_transform.affine_inverse()
	var sources:Array[MeshInstance3D]=[]
	for visual:MeshInstance3D in root.find_children("Visual","MeshInstance3D",true,false):
		if not visual.visible or not visual.mesh or Prop.dynamic(visual):continue
		var i:=sources.size()
		if i>=inn.parts.size() or String(root.get_path_to(visual))!=inn.paths[i+1]:return false
		var source:Array=inn.parts[i]
		if visual.mesh.resource_path!=source[0] or not (inverse*visual.global_transform).is_equal_approx(source[1]):return false
		sources.append(visual)
	if sources.size()!=inn.parts.size():return false
	var shapes:={}
	for family in inn.shapes:
		var shape:=load_shape(inn.shapes[family])
		if not shape:return false
		shapes[family]=shape
	for family in shapes:
		var item:=MeshInstance3D.new()
		item.name="InnSurface%d"%family
		item.mesh=shapes[family]
		item.mesh.surface_set_material(0,weather.material(family))
		root.add_child(item)
	for visual in sources:visual.hide()
	weather.surface_count=inn.surfaces
	weather.part_paths=inn.paths.duplicate()
	root.set_meta("baked_inn",true)
	return true

# The actual Godot 3D MultiMesh buffer layout is three rows of four floats.
# Build it from the source transforms even in the headless dummy renderer.
static func record(host,key:String,sources:Array,inverse:Transform3D,originals:Dictionary):
	var first:MeshInstance3D=sources[0]
	if not originals.has(first):return
	var path:String=originals[first]
	var paths:=PackedStringArray()
	var buffer:=PackedFloat32Array()
	var bounds:=AABB()
	var box:=first.mesh.get_aabb()
	for visual:MeshInstance3D in sources:
		if originals.get(visual,"")!=path or visual.mesh!=first.mesh:return
		var name:=String(host.get_path_to(visual))
		if "@" in name:return
		var tr:=inverse*visual.global_transform
		bounds=tr*box if paths.is_empty() else bounds.merge(tr*box)
		paths.append(name)
		for i in 3:
			buffer.append_array([tr.basis.x[i],tr.basis.y[i],tr.basis.z[i],tr.origin[i]])
	var cells:Dictionary=host.get_meta("bake_cells")
	cells[key]={"id":first.get_parent().get_meta("module_id"),"paths":paths,"mesh":path,"buffer":buffer,"box":bounds}

static func match_sources(host,cell:Dictionary,inverse:Transform3D)->Array:
	var sources:=[]
	var buf:PackedFloat32Array=cell.buffer
	if buf.size()!=cell.paths.size()*12:return []
	for path in cell.paths:
		var visual:=host.get_node_or_null(path) as MeshInstance3D
		if not visual or not visual.visible or not visual.mesh or visual.mesh.resource_path!=cell.mesh:return []
		var part:=visual.get_parent()
		if part.get_meta("module_id","")!=cell.id or part.has_meta("swinging") or Prop.dynamic(part):return []
		if visual.material_override or visual.has_meta("master_kind"):return []
		for s in visual.get_surface_override_material_count():
			if visual.get_surface_override_material(s):return []
		var k:=sources.size()*12
		var tr:=inverse*visual.global_transform
		for i in 3:
			if not is_equal_approx(tr.origin[i],buf[k+3]) or not is_equal_approx(tr.basis.x[i],buf[k]) or not is_equal_approx(tr.basis.y[i],buf[k+1]) or not is_equal_approx(tr.basis.z[i],buf[k+2]):return []
			k+=4
		sources.append(visual)
	return sources

static func install_cells(host,batches:Node3D,cache:Dictionary,library:Dictionary,compact:Dictionary):
	var shapes:={}
	var inverse:=batches.global_transform.affine_inverse()
	for key in cache.get("cells",{}):
		var cell:Dictionary=cache.cells[key]
		if not library.has(cell.id):continue
		var sources:=match_sources(host,cell,inverse)
		if sources.is_empty():continue
		if not shapes.has(cell.id):
			var shape:=load_shape(cache.shapes[cell.id])
			if not shape:continue
			shape.surface_set_material(0,library[cell.id])
			shapes[cell.id]=shape
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=shapes[cell.id]
		multi.instance_count=sources.size()
		multi.buffer=cell.buffer
		# Exact static bounds let the renderer cull this cell before the first
		# per-instance AABB update. Animated lights are never in these groups.
		multi.custom_aabb=cell.box
		var drawing:=MultiMeshInstance3D.new()
		drawing.name=key
		drawing.multimesh=multi
		batches.add_child(drawing)
		for visual in sources:
			compact[visual.mesh]=multi.mesh
			visual.mesh=multi.mesh
			visual.hide()
	batches.set_meta("baked_cells",batches.get_child_count())
