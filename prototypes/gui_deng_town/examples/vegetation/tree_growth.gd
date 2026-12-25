extends Node3D
## Four small, isolated studies. No edits to the town scene.
const Specimen = preload("res://addons/procedural_trees/tree.gd")
const Field = preload("res://addons/environment_influence/field.gd")
const Patch = preload("res://addons/environment_influence/patch.gd")
const WALL := AABB(Vector3(-.84,0,-2.6),Vector3(.06,3.18,5.2))
const ROOF := AABB(Vector3(-2.36,4.01,-2.7),Vector3(1.77,.055,5.4))
const ROAD := AABB(Vector3(.96,.02,-4.),Vector3(3.,4.95,8.))
@export_enum("Cliff","Courtyard","Bank","Avenue") var study := 1
var plant := Specimen.new()
var field
var patch
var camera := Camera3D.new()
var wall: Node3D
var roof: Node3D
var lower: Node3D
var enabled := true
var stage := 0
var slope := -.37

func _ready():
	var world := WorldEnvironment.new()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("819395")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("d5e5f4")
	sky.ambient_light_energy = .54
	sky.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	sky.tonemap_exposure = .86
	world.environment = sky
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,34,0)
	sun.light_color = Color("ffe6bd")
	sun.light_energy = .8
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 32
	add_child(sun)
	add_child(camera)
	wide()
	plant.species = study
	plant.restore()
	plant.clearance = .16
	plant.name = "Specimen"
	match study:
		0: cliff()
		1: courtyard()
		2: bank()
		3: avenue()
	add_child(plant)
	configure(true)

func wide():
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = [10.25,10.45,8.6,10.2][study]
	camera.position = Vector3(5.6,5.7,14.) if study==1 else Vector3(-4.,6.,15.)
	camera.look_at(to_global(Vector3(0,[2.3,3.24,2.37,3.3][study],0)))

func block(p:Vector3,size:Vector3,color:String,layer:=0,parent:Node3D=self) -> Node3D:
	var node := StaticBody3D.new() if layer else Node3D.new()
	parent.add_child(node)
	node.position = p
	if layer:
		node.collision_layer = layer
		var hit := CollisionShape3D.new()
		hit.shape = BoxShape3D.new()
		hit.shape.size = size
		node.add_child(hit)
	var visual := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	visual.mesh = BoxMesh.new()
	visual.mesh.size = size
	visual.material_override = mat
	node.add_child(visual)
	return node

func courtyard():
	block(Vector3(0,-.26,0),Vector3(8,.5,6),"727868",1)
	for i in 8:
		for j in 6:
			block(Vector3(i-3.5,-.013,j-2.5),Vector3(.985,.028,.985),["777366","857e70","767467"][(i*7+j*5)%3])
	wall = block(WALL.get_center(),WALL.size,"ae9980",2)
	for z in [-2.46,2.46]:
		block(Vector3(0,0,z),Vector3(.2,3.18,.18),"664939",0,wall)
	block(Vector3(0,-1.34,0),Vector3(.19,.5,5.2),"505756",0,wall)
	block(Vector3(0,1.56,0),Vector3(.23,.09,5.23),"343c42",0,wall)
	roof = block(ROOF.get_center(),ROOF.size,"38454d",2)
	for i in 28:
		block(Vector3(0,.05,i*.195-2.63),Vector3(1.78,.067,.068),"516168",0,roof)
	for z in [-2.48,2.48]:
		block(Vector3(-.35,-2.02,z),Vector3(.18,4.,.18),"633f2e",0,roof)

func bank():
	block(Vector3(-2.,-.34,0),Vector3(6.4,.68,6),"515f47",1)
	block(Vector3(3.15,-.55,0),Vector3(3.9,.51,6),"315362")
	for i in 16:
		block(Vector3(1.22,-.21,i*.37-2.8),Vector3(.3,.45,.34),"777463").rotation.y = sin(i*32.)*.35
	for i in 26:
		block(Vector3(1.9+fmod(i*1.43,2.65),-.288,sin(i*3.7)*2.8),Vector3(.15+absf(sin(i))*.52,.008,.033),"88b2aa")
	field = Field.new()
	field.extent = 14.
	add_child(field)
	patch = Patch.new()
	patch.kind = Patch.Kind.SPRING
	patch.radius = 3.
	patch.position.x = 1.7
	field.add_child(patch)
	field.rebuild()
	plant.influence = field

func cliff():
	for sign_x in [-1,1]:
		var basis := Basis(Vector3.BACK,slope)
		var slab := block(basis*Vector3(sign_x*1.8,-.43,0),Vector3(3.6,.86,5.),"687560",1)
		slab.rotation.z = slope
		if sign_x==1: lower = slab
		for i in 7:
			var rock := block(Vector3(.03,-1.,i*.687-2.08),Vector3(3.48,1.38+.57*sin(i*13.),.84),"576366",0,slab)
			rock.rotation.x = sin(i)*.3
	plant.growth.direction = Vector3.RIGHT

func avenue():
	block(Vector3.ZERO-Vector3.UP*.24,Vector3(8,.48,8),"586747",1)
	for i in 10:
		block(Vector3(2.46,.005,i*.8-3.6),Vector3(3.,.028,.78),"776d60")
		block(Vector3(.89,.045,i*.8-3.6),Vector3(.135,.11,.79),"69675d")
	for z in [-3.7,3.7]:
		for x in [1.,3.9]:
			block(Vector3(x,.34,z),Vector3(.14,.68,.14),"625549")
			block(Vector3(x,.71,z),Vector3(.17,.08,.17),"bb9365")

func configure(on:bool):
	enabled = on
	match study:
		0:
			plant.growth.strength = .78 if on else 0.
			plant.snap_roots = on
		1: plant.avoid = on
		2: plant.growth.environment_strength = .92 if on else 0.
		3:
			plant.exclusions.clear()
			if on: plant.exclusions.append(ROAD)
	plant.refresh()

# Extra states used by the validation camera, also accessible with Tab.
func variant(index:int):
	stage = index%3
	configure(true)
	match study:
		1:
			roof.position.y = ROOF.get_center().y+(20. if stage else 0.)
			wall.position.x = WALL.get_center().x-(20. if stage==2 else 0.)
			roof.visible = stage==0
			wall.visible = stage!=2
		2:
			patch.position.x = -1.7 if stage else 1.7
			field.rebuild()
			plant.growth.strength = 1. if stage==2 else 0.
		0:
			rotation.y = .91 if stage else 0.
			lower.visible = stage!=2
			lower.position = Basis(Vector3.BACK,slope)*Vector3(1.8,-.43,0)-Vector3.UP*(10. if stage==2 else 0.)
		3:
			plant.growth.direction = Vector3.RIGHT
			plant.growth.strength = .43 if stage==1 else 0.
			configure(stage!=2)
	plant.refresh()

func _unhandled_key_input(event):
	if event.is_pressed() and not event.is_echo():
		match event.keycode:
			KEY_SPACE:
				var turn_on := not enabled
				variant(0)
				configure(turn_on)
			KEY_TAB: variant(stage+1)
			KEY_D: plant.debug_growth = not plant.debug_growth
			KEY_R: plant.refresh()
			KEY_W:
				plant.material_override = null if plant.material_override else preload("res://addons/vegetation_wind/wind.gd").new().material("willow" if study==2 else "pine")
