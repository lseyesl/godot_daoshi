extends RefCounted
const BRUSH = preload("painted.gdshader")
const PAINT = {
	"plaster":preload("paint/plaster.png"),
	"wood":preload("paint/wood.png"),
	"tile":preload("paint/tile.png"),
	"stone":preload("paint/stone.png")
}

static func make(key:String, metres:float, tint:Color, roughness:float, vertex := false):
	var mat := ShaderMaterial.new()
	mat.shader = BRUSH
	mat.set_shader_parameter("pigment", PAINT[key])
	mat.set_shader_parameter("metres", metres)
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("roughness", roughness)
	mat.set_shader_parameter("vertex_tint", vertex)
	mat.set_shader_parameter("paving", key=="stone")
	mat.set_shader_parameter("timber", key=="wood")
	return mat

static func palette(wet := false) -> Dictionary:
	var wall = make("plaster",3.2,Color(.83,.86,.88),.91)
	var wood = make("wood",1.65,Color(.81,.81,.75),.76)
	var rock = make("tile",1.5,Color(1.25,1.2,1.04),.72)
	return {
		"plaster_lime":wall, "plaster_damaged":wall,
		"wood_aged":wood, "wood_rough":wood,
		"tile_grey":make("tile",1.9,Color(1.,.97,.84),.68),
		"stone_moss":rock, "stone_rock":rock,
		"stone_paving":make("stone",2.3,Color.WHITE,.29 if wet else .82),
		"paving_tinted":make("stone",2.3,Color.WHITE,.29 if wet else .82,true),
		"wood_tinted":make("wood",1.65,Color.WHITE,.74,true)
	}
