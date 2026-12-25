extends SceneTree
const Lib=preload("res://addons/material_library/library.gd")
var failures:=0
func check(value:bool,label:String):
	if not value:
		push_error(label)
		failures+=1

func _initialize():call_deferred("run")
func run():
	var lib=Lib.new()
	for id in Lib.BUILTINS:
		var p=lib.presets[id]
		check(p.title!="" and p.source!="" and p.category!="" and p.tags!="",id)
		check(ResourceLoader.exists(Lib.ROOT+"thumbnails/"+id+".png"),"thumbnail "+id)
		check(lib.get_material(id).shader==Lib.SHADER,"shader "+id)
	check(lib.search("旧木","木作").has("wood_aged") and lib.search("石阶").has("stone_rock"),"search")
	check(is_equal_approx(lib.presets.stone_paving.parameters.metres,2.65) and is_equal_approx(lib.presets.stone_rock.parameters.metres,1.85),"metric projection")
	var dir="user://ml_"+str(OS.get_process_id())
	var p=Lib.Preset.new()
	p.id="base_only"
	p.title="测试灰"
	p.albedo=lib.presets.plaster_lime.albedo
	var path=dir+"/a.tres"
	check(lib.save_new(p,path)==OK,"save custom")
	check(lib.save_new(p,dir+"/b.tres")==ERR_ALREADY_EXISTS,"reject overwrite")
	lib.refresh(dir)
	var copy=lib.presets.base_only
	check(copy.albedo==p.albedo and copy.channels().count("缺失")==2,"albedo-only reload")
	check(not lib.get_material(p.id).get_shader_parameter("has_normal") and not lib.get_material(p.id).get_shader_parameter("has_rough"),"fallback flags")
	ResourceSaver.save(p,dir+"/b.tres")
	lib.refresh(dir)
	check(lib.conflicts.size()==1 and "a.tres" in lib.conflicts[0] and "b.tres" in lib.conflicts[0],"collision report")
	for f in [path,dir+"/b.tres",dir]:DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var mesh:=ArrayMesh.new()
	var arrays=BoxMesh.new().get_mesh_arrays()
	for i in 2:mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var a=MeshInstance3D.new()
	var b=MeshInstance3D.new()
	a.mesh=mesh
	b.mesh=mesh
	root.add_child(a)
	root.add_child(b)
	var shared=lib.get_material("wood_rough")
	check(lib.apply(a,"0","wood_rough") and a.get_active_material(0)==shared,"surface override")
	check(a.get_active_material(1)==null and b.get_active_material(0)==null and mesh.surface_get_material(0)==null,"shared mesh untouched")
	var edit=lib.get_material("wood_rough",{"aging":.9,"wet":.12})
	check(edit==lib.get_material("wood_rough",{"wet":.12,"aging":.9}) and edit!=shared,"deduplicate")
	check(lib.presets.wood_rough.parameters.aging==0.,"immutable preset")
	a.material_override=StandardMaterial3D.new()
	check(not lib.apply(a,"0","tile_grey"),"whole-node conflict")
	a.material_override=null
	var special=StandardMaterial3D.new()
	special.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	for protected in [special,ShaderMaterial.new()]:
		a.set_surface_override_material(1,protected)
		check(not lib.apply(a,"1","tile_grey") and a.get_active_material(1)==protected,"protected")
	var studio=preload("res://addons/material_library/studio.gd").new()
	root.add_child(studio)
	for i in 4:studio.preview(lib.presets.wood_rough,i,i*15,true,i)
	check(shared.get_shader_parameter("wet")==0.,"preview isolation")
	studio.free()
	a.free()
	b.free()
	print("Material Library presets / mesh / preview failures ",failures)
	quit(int(failures>0))
