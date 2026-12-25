extends SceneTree
func _initialize():
	var style = preload("res://addons/art_style/style.gd").new()
	var a := MeshInstance3D.new()
	a.mesh = BoxMesh.new()
	a.mesh.material = StandardMaterial3D.new()
	a.mesh.material.set_meta("ml_id","wood_aged")
	var b := MeshInstance3D.new()
	b.mesh = a.mesh
	var ink := StandardMaterial3D.new()
	style.bind_library(a)
	for i in 2:
		style.apply_profile("test",{"wood_aged":ink})
		assert(a.get_active_material(0) == ink and b.get_active_material(0) == a.mesh.material)
	style.apply_profile("unknown")
	assert(a.get_surface_override_material(0) == null)
	b.material_override = a.mesh.material
	style.bind_library(b)
	style.apply_profile("test",{"wood_aged":ink})
	assert(b.material_override == ink)
	a.free()
	style.apply_profile("low_poly")
	assert(b.material_override == b.mesh.material)
	b.free()
	var paint = preload("res://addons/art_style/painted.gd")
	var dry = paint.palette()
	var wet = paint.palette(true)
	for key in dry:
		assert(dry[key].get_shader_parameter("pigment").get_width()>0)
	assert(dry.stone_paving.get_shader_parameter("roughness") > wet.stone_paving.get_shader_parameter("roughness"))
	print("art style OK")
	quit()
