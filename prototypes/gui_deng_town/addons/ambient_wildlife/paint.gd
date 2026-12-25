@tool
extends RefCounted
const INK=preload("wash.gdshader")
const FUR=preload("fur.svg")
const PLUME=preload("plume.svg")
const SCALE=preload("scales.svg")
const FLECK=preload("fleck.svg")

static func make(kind:String,amount:float):
	var settings=[PLUME,13.,"b98d54",.19]
	match kind:
		"cat":settings=[FUR,4.1,"485673",.21]
		"crow_head":settings=[FUR,9.,"425673",.24]
		"sparrow_head":settings=[FUR,9.,"bc844e",.17]
		"rat":settings=[FUR,6.,"a97952",.17]
		"crow":settings=[PLUME,6.5,"486889",.27]
		"sparrow":settings=[PLUME,6.5,"c58746",.17]
		"fish":settings=[SCALE,8.4,"427f79",.48]
		"snake":settings=[SCALE,10.,"857338",.35]
		"frog":settings=[FLECK,7.,"517148",.36]
		"bat":settings=[FUR,8.,"773e43",.19]
		"dragonfly","firefly":settings=[PLUME,26.,"58a39d",.36]
		"spider":settings=[FLECK,31.,"a06339",.22]
	var mat=ShaderMaterial.new()
	mat.shader=INK
	mat.set_shader_parameter("brush",settings[0])
	mat.set_shader_parameter("repeat_per_metre",settings[1])
	mat.set_shader_parameter("pigment",Color(settings[2]))
	mat.set_shader_parameter("gloss",settings[3])
	mat.set_shader_parameter("strength",amount)
	return mat
