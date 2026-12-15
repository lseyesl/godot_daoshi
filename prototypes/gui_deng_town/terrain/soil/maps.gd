extends RefCounted
const MAPS={
	"soil_color":preload("brown_mud_leaves_01_diff_1k.jpg"),
	"soil_normal":preload("brown_mud_leaves_01_nor_gl_1k.jpg"),
	"soil_roughness":preload("brown_mud_leaves_01_rough_1k.jpg")
}
static func fallback():
	var mat=ShaderMaterial.new()
	mat.shader=preload("fallback.gdshader")
	for key in MAPS:mat.set_shader_parameter(key,MAPS[key])
	return mat
