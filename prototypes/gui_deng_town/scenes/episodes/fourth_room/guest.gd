extends "res://scripts/world/landscape_builder.gd"
## The room follows the inn anchor but occupies its own vertical layer.
const BOOK=Vector3(.65,.80,-2.68)
func prop(scene:PackedScene,at:Vector3,yaw:=0.):
	var piece=scene.instantiate()
	piece.position=at
	piece.rotation.y=yaw
	add_child(piece)
	return piece

func light(at:Vector3,color:String,power:float,radius:float):
	var lamp=OmniLight3D.new()
	lamp.position=at
	lamp.light_color=Color(color)
	lamp.light_energy=power
	lamp.omni_range=radius
	add_child(lamp)

func _ready():
	collider(Vector3(0,-.1,0),Vector3(6.6,.2,8.4),0.)
	for i in 24:
		block(Vector3((i-11.5)*.27,-.061,0),Vector3(.268,.12,8.2),["50382e","553b2d","49332a","47312a"][i%4])
	block(Vector3(0,3.55,0),Vector3(6.6,.18,8.4),"231c18",0,true)
	for side in [-1.,1.]:
		block(Vector3(side*3.3,1.7,0),Vector3(.2,3.6,8.4),"66554a",0,true)
		block(Vector3(0,1.7,side*4.15),Vector3(6.6,3.6,.2),"50443b",0,true)
		for i in 5:
			block(Vector3(side*3.1,1.7,i*1.96-3.92),Vector3(.19,3.5,.19),"342019")
			block(Vector3(i*1.51-3.02,1.7,side*3.95),Vector3(.16,3.5,.18),"342019")
		for h in [.15,.7,2.9]:
			block(Vector3(side*3.12,h,0),Vector3(.14,.13,8.1),"3f281e")
			block(Vector3(0,h,side*3.97),Vector3(6.3,.13,.16),"38221b")
	for z in [-3.9,-1.98,0,1.98,3.9]:
		block(Vector3(0,3.2,z),Vector3(6.48,.35,.22),"33201c")
	# Cold lattice opposite the only occupied place setting.
	block(Vector3(3.03,1.78,-1.1),Vector3(.05,1.88,2.86),"6c8a92")
	for i in 17:
		block(Vector3(2.97,1.78,-2.5+i*.175),Vector3(.07,1.91,.045),"241c19")
	for h in [.84,1.14,2.38,2.71]:
		block(Vector3(2.97,h,-1.1),Vector3(.08,.055,2.86),"241c19")
	light(Vector3(2.32,2.,-.9),"88c7e2",1.4,5.8)
	# Box bed, faded curtains, one pillow and one folded quilt.
	block(Vector3(-2.13,.29,-1.5),Vector3(1.64,.58,2.65),"382019",0,true)
	block(Vector3(-2.13,.63,-1.5),Vector3(1.58,.1,2.58),"90765d")
	block(Vector3(-2.12,.76,-2.38),Vector3(.86,.16,.41),"b49973")
	block(Vector3(-2.12,.77,-.78),Vector3(1.54,.17,.93),"3c5450")
	for z in [-2.81,-.19]:
		for x in [-2.94,-1.32]:
			block(Vector3(x,1.47,z),Vector3(.088,2.62,.088),"542d20")
		for i in 6:
			block(Vector3(-1.31+i%2*.04,1.68,z+signf(-1.5-z)*.073*i),Vector3(.07,2.11,.082),["742d24","52231e"][i%2])
	block(Vector3(-2.13,2.78,-1.5),Vector3(1.79,.17,2.8),"48251b")
	prop(preload("res://scenes/parts/props/table.tscn"),Vector3(.72,0,-2.7))
	prop(preload("res://scenes/parts/props/stool.tscn"),Vector3(1.63,0,-2.03),.4)
	prop(preload("res://scenes/parts/props/ledger.tscn"),BOOK,-.13)
	prop(preload("res://scenes/parts/props/prop_oil_lamp.tscn"),Vector3(1.18,.8,-2.8))
	prop(preload("res://scenes/parts/props/prop_wash_basin.tscn"),Vector3(-2.33,0,1.5))
	light(Vector3(1.18,1.38,-2.8),"ffa354",1.44,4.55)
	light(Vector3(-.8,2.15,2.38),"ed9d5e",.81,4.6)
	for i in 3:
		var x=.17+i*.52
		block(Vector3(x,1.87,-3.91),Vector3(.46,1.66,.045),"38201c")
		block(Vector3(x,1.87,-3.87),Vector3(.39,1.53,.045),"ba9762")
		var nameplate=Label3D.new()
		nameplate.text="沈\n照"
		nameplate.modulate=Color("381f14")
		nameplate.outline_size=0
		nameplate.font_size=74
		nameplate.pixel_size=.004
		nameplate.position=Vector3(x,1.9,-3.83)
		add_child(nameplate)
	for i in 10:
		block(Vector3((i-4.5)*.146,1.26,3.85),Vector3(.14,2.52,.1),"66392a")
	finish()
