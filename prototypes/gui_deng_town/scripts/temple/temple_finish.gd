extends RefCounted
## Shared by the two temple gates and their courtyards. Geometry already carries the kit tints.
const SURFACE=preload("res://addons/environment_materials/temple.gdshader")
const GRANITE=preload("res://addons/material_library/textures/rock_boulder_dry.jpg")
const WOOD=preload("res://addons/material_library/textures/rough_wood.jpg")
const PLASTER=preload("res://addons/material_library/textures/damaged_plaster.jpg")
var library={}

static func finish(texture,scale_m:float,amount:float,level:=32.,rock:=false) -> ShaderMaterial:
	var mat=ShaderMaterial.new()
	mat.shader=SURFACE
	mat.set_shader_parameter("grain_map",texture)
	mat.set_shader_parameter("metres",scale_m)
	mat.set_shader_parameter("dampness",amount)
	mat.set_shader_parameter("base_height",level)
	mat.set_shader_parameter("mineral",rock)
	return mat

func _init():
	var wood=finish(WOOD,1.86,.61)
	var wall=finish(PLASTER,2.9,.78)
	var paving=finish(GRANITE,2.05,.6)
	var tile=finish(GRANITE,1.42,.49)
	for key in ["gate_roof","hall_roof_ruined","archive_lower_roof","archive_upper_roof","side_doorway_roof"]:
		library["temple_"+key]=tile
	for key in ["gate_post","gate_beams","hall_beams","closed_bay","hall_post","cloister_bay","cloister_ruin"]:
		library["temple_"+key]=wood
	for key in ["wall_3m","wall_broken_3m","wall_pier","hall_wall_3m"]:
		library["temple_"+key]=wall
	# Stone bottoms sit 4–14 mm above the source plane; seat them in the earth.
	paving.set_shader_parameter("bedding_depth",.020)
	for key in ["paving_1","paving_2","paving_3"]:
		library["temple_"+key]=paving
	var granite=finish(GRANITE,1.82,.6)
	for key in ["stairs","hall_plinth","rubble","stone_lantern"]:
		library["temple_"+key]=granite
	library["temple_ground"]=finish(GRANITE,2.7,.93)
	library["temple_ground"].set_shader_parameter("courtyard_soil",true)

static func dress_gate(hill):
	preload("eaves.gd").install(hill.get_node("RuinedTemple"))
	# Inscribed from right to left, relative to the plaque mesh, facing the uphill approach.
	for outer in [true,false]:
		var beams=hill.get_node("RuinedTemple/temple_gate_beams"+("2" if outer else ""))
		var plaque=Label3D.new()
		plaque.name="Inscription"
		plaque.text="邊 無 海 苦" if outer else "岸 是 頭 回"
		plaque.position=Vector3(0,2.347,1.197)
		plaque.font_size=96
		plaque.pixel_size=.00217
		plaque.modulate=Color("c19c60")
		plaque.outline_size=0
		plaque.shaded=true
		beams.add_child(plaque)
		var x=102.5 if outer else 117.16
		# A single lamp on the inner gate continues the line of light from the last stair.
		if not outer:
			hill.lantern(Vector3(x-1.07,34.03,-29.1))
			var lamp=hill.get_child(-1)
			lamp.omni_range=5.3
			lamp.light_energy=1.85
			hill.lanterns.append(lamp)
		# Old prayer slips are concentrated on the sheltered side of the posts.
		for side in [-1,1]:
			var start=Vector3(x-1.17,34.43,-27.+side*2.09)
			hill.block(start,Vector3(.026,.032,1.18),"5b4231")
			for i in 5:
				if i==(1 if outer else 3):continue
				var h=.22+.055*((i*3+side+5)%5)
				var paper=start+Vector3(-.01,-h*.5,(i-2)*.19)
				hill.block(paper,Vector3(.018,h,.108),"afa081" if i%3 else "743927",.09*side*i)
				hill.block(paper+Vector3(-.013,h*.19,0),Vector3(.01,.064,.048),"642c23")
