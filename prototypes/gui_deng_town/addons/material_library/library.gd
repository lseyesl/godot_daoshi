@tool
extends RefCounted
const Preset=preload("preset.gd")
const Link=preload("link.gd")
const SHADER=preload("library.gdshader")
const BUILTINS=["wood_rough","wood_aged","plaster_lime","plaster_damaged","stone_moss","stone_paving","stone_rock","tile_grey"]
const ROOT="res://addons/material_library/"
var presets:={}
var conflicts:=PackedStringArray()
var cache:={}

func _init():
	refresh()

func refresh(directory:="res://materials"):
	presets.clear()
	conflicts.clear()
	cache.clear()
	for id in BUILTINS:
		register(load(ROOT+"presets/"+id+".tres"))
	scan(directory)

func scan(path:String):
	if not DirAccess.dir_exists_absolute(path):return
	for file in ResourceLoader.list_directory(path):
		if file.ends_with("/"):scan(path.path_join(file))
		elif file.ends_with(".tres"):
			var item=load(path.path_join(file))
			if item is Preset:register(item)

func register(item:Preset)->bool:
	if not item or item.id.is_empty():return false
	if presets.has(item.id):
		conflicts.append("ID 冲突 %s · %s 与 %s"%[item.id,presets[item.id].resource_path,item.resource_path])
		return false
	presets[item.id]=item
	return true

func search(query:String,category:="")->Array:
	var ids:=[]
	for item in presets.values():
		if category!="" and item.category!=category:continue
		if (item.id+" "+item.title+" "+item.tags).to_lower().contains(query.strip_edges().to_lower()):
			ids.append(item.id)
	return ids

func save_new(item:Preset,path:String)->Error:
	if not item.id.is_valid_identifier() or item.title.strip_edges().is_empty() or not path.ends_with(".tres"):return ERR_INVALID_PARAMETER
	if presets.has(item.id) or FileAccess.file_exists(path):return ERR_ALREADY_EXISTS
	var err:=DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if err!=OK:return err
	var copy=item.duplicate(true)
	err=ResourceSaver.save(copy,path)
	if err==OK:register(load(path))
	return err

static func make(item:Preset,changes:={})->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=SHADER
	mat.resource_name=item.title
	mat.set_meta("ml_id",item.id)
	mat.set_meta("ml_changes",changes.duplicate(true))
	for channel in ["albedo","normal_gl","roughness"]:
		mat.set_shader_parameter(channel,item.get(channel))
	mat.set_shader_parameter("has_color",item.albedo!=null)
	mat.set_shader_parameter("has_normal",item.normal_gl!=null)
	mat.set_shader_parameter("has_rough",item.roughness!=null)
	var args:=item.parameters.duplicate()
	args.merge(changes,true)
	for key in args:mat.set_shader_parameter(key,args[key])
	return mat

func get_material(id:String,changes:={},field:Node=null)->ShaderMaterial:
	var keys:=changes.keys()
	keys.sort()
	var values:=[id,field.get_instance_id() if field else 0]
	for key in keys:values.append([key,changes[key]])
	var token:=var_to_bytes(values).hex_encode()
	if cache.has(token):
		var existing=cache[token].get_ref()
		if existing:return existing
	if cache.size()>128:
		for k in cache.keys():
			if not cache[k].get_ref():cache.erase(k)
	var mat:=make(presets[id],changes)
	mat.resource_local_to_scene=field!=null
	cache[token]=weakref(mat)
	return mat

static func slots(target:Node)->Array:
	if target is MeshInstance3D and target.mesh:
		var result:=[]
		for i in target.mesh.get_surface_count():result.append(str(i))
		return result
	if target.has_method("fit_roof") and "plaster" in target and "timber" in target:return ["timber","plaster"]
	if target.has_method("fit_building") and "tiles" in target and "wood" in target:return ["tiles","wood"]
	if target is Path3D and target.has_method("path_outline") and "stone" in target:return ["stone"]
	return []

static func current(target:Node,slot:String):
	if target is MeshInstance3D:return target.get_surface_override_material(int(slot))
	return target.get(slot)

static func reason(target:Node,slot:String)->String:
	if not slots(target).has(slot):return "不支持此节点或槽位"
	var reserved=target.get_node_or_null("ML_"+slot)
	if reserved and not reserved is Link:return "绑定节点重名"
	var mat=current(target,slot)
	if target is MeshInstance3D:
		if target.material_override:return "整节点材质覆盖冲突"
		if target.material_overlay:return "已有叠加特效"
		if not mat:mat=target.mesh.surface_get_material(int(slot))
	if not mat:return ""
	if mat.next_pass:return "多通道特效"
	if mat is ShaderMaterial:return "" if mat.shader==SHADER else "自定义着色器或风动"
	if not mat is BaseMaterial3D or mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:return "透明或特殊材质"
	return ""

static func linked(target:Node,slot:String):
	var link=target.get_node_or_null("ML_"+slot)
	return link.get_node_or_null(link.field_path) if link is Link else null

static func assign(target:Node,slot:String,mat:Material,field:Node=null):
	var name:="ML_"+slot
	var old=target.get_node_or_null(name)
	if old is Link:old.free()
	if target is MeshInstance3D:target.set_surface_override_material(int(slot),mat)
	else:target.set(slot,mat)
	if field:
		var link:=Link.new()
		link.name=name
		link.slot=slot
		target.add_child(link)
		link.owner=target.owner if target.owner else target
		link.field_path=link.get_path_to(field)
		link.connect_field()

func apply(target:Node,slot:String,id:String,changes:={},field:Node=null)->bool:
	if not presets.has(id) or reason(target,slot)!="":return false
	assign(target,slot,get_material(id,changes,field),field)
	return true
