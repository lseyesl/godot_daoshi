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
	var wall = make("plaster",3.2,Color(.75,.78,.80),.91)
	var wood = make("wood",1.65,Color(.81,.81,.75),.76)
	var rock = make("tile",1.5,Color(1.25,1.2,1.04),.72)
	var cliff = make("plaster",2.6,Color.WHITE,.89,true)
	cliff.set_shader_parameter("mineral",true)
	cliff.set_shader_parameter("flecks",PAINT.tile)
	var colors = {
		"rock_tinted":cliff,
		"plaster_lime":wall, "plaster_damaged":wall,
		"wood_aged":wood, "wood_rough":wood,
		"tile_grey":make("tile",1.9,Color(1.,.97,.84),.68),
		"stone_moss":rock, "stone_rock":rock,
		"stone_paving":make("stone",2.3,Color.WHITE,.82),
		"paving_tinted":make("stone",2.3,Color.WHITE,.82,true),
		"wood_tinted":make("wood",1.65,Color.WHITE,.74,true)
	}
	moisture(colors,1. if wet else 0.)
	return colors

static func moisture(colors:Dictionary, amount:float):
	var wet := clampf(amount,0.,1.)
	for key in ["stone_paving","paving_tinted"]:
		var mat:ShaderMaterial = colors[key]
		mat.set_shader_parameter("wetness",wet)
		mat.set_shader_parameter("roughness",lerpf(.82,.29,wet))

## Reuse this dictionary across a neighbourhood. Base and slab expect vertex colour.
static func mid_palette() -> Dictionary:
	var result := {}
	var names := ["post","beam","tile","lime","base","slab"]
	for i in names.size():
		var mat := ShaderMaterial.new()
		mat.shader = preload("mid_poly.gdshader")
		mat.set_shader_parameter("kind",i)
		mat.set_shader_parameter("strokes",PAINT.wood if i<2 else (PAINT.tile if i==2 else PAINT.plaster))
		mat.set_shader_parameter("patches",PAINT.plaster)
		result[names[i]] = mat
	return result
