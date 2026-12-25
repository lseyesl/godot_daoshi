extends RefCounted
# Shared by species inside one scene. Mesh origin is the plant root.
var materials:Dictionary={}

func material(kind:String):
	if not materials.has(kind):
		var profile={"grass":Vector3(.065,.38,2.5),"bamboo":Vector3(.25,6.,1.25),
			"willow":Vector3(.23,4.,.85),"pine":Vector3(.085,5.,.67)}[kind]
		var m=ShaderMaterial.new()
		m.shader=preload("wind.gdshader")
		if kind in ["pine","willow"]:
			m.set_shader_parameter("paint_tree",true)
			m.set_shader_parameter("ink_sprig",preload("res://addons/procedural_trees/ink_sprig.svg"))
		m.set_shader_parameter("amplitude",profile.x)
		m.set_shader_parameter("height",profile.y)
		m.set_shader_parameter("rate",profile.z)
		materials[kind]=m
	return materials[kind]

func strength(value:float):
	for m in materials.values():m.set_shader_parameter("strength",value)
