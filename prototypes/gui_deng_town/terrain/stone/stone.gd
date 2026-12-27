extends RefCounted

# World projection keeps the scale continuous across junctions and individual treads.
static func material(paving:bool, tint:Color=Color.WHITE)->StandardMaterial3D:
	var m=StandardMaterial3D.new()
	m.albedo_color=tint
	m.albedo_texture=preload("res://addons/material_library/textures/cobblestone_floor_08.jpg") if paving else preload("res://addons/material_library/textures/rock_boulder_dry.jpg")
	m.normal_enabled=true
	m.normal_texture=preload("res://addons/material_library/textures/cobblestone_floor_08_nor_gl.jpg") if paving else preload("res://addons/material_library/textures/rock_boulder_dry_nor_gl.jpg")
	m.normal_scale=.78 if paving else .48
	m.roughness_texture=preload("res://addons/material_library/textures/cobblestone_floor_08_rough.jpg") if paving else preload("res://addons/material_library/textures/rock_boulder_dry_rough.jpg")
	m.uv1_triplanar=true
	m.uv1_world_triplanar=true
	m.uv1_scale=Vector3.ONE/(2.65 if paving else 1.85)
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m
