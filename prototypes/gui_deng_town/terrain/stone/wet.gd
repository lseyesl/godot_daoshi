extends RefCounted
## Use library parameters with the existing project's canonical 1K textures.
const Library=preload("res://addons/material_library/library.gd")
const Stone=preload("stone.gd")
static var templates:={}

static func make(paved:bool,tint:Color):
	if not templates.has(paved):
		var id="stone_paving" if paved else "stone_rock"
		var preset=load(Library.ROOT+"presets/"+id+".tres").duplicate(false)
		var original=Stone.material(paved)
		preset.albedo=original.albedo_texture
		preset.normal_gl=original.normal_texture
		preset.roughness=original.roughness_texture
		templates[paved]=preset
	return Library.make(templates[paved],{"tint":tint,"blend":1.,"relief":.64 if paved else .45,
		"rough":.64 if paved else .79,"vertex_mix":0.,"wear":.18,"stain":.035,"puddle":0.})
