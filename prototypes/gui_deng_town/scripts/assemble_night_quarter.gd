extends "res://scripts/assemble.gd"
## Assemble editable riverside buildings from the existing low-poly roof and prop kits.

const BUILDINGS := "res://scenes/buildings/"
const ORIGINAL := "res://scenes/parts/"
const TEMPLE := "res://scenes/temple_parts/"
const MIST := preload("res://assets/temple-ground-mist.gdshader")
const CANVAS := {
	"lime": Color("#9b8d77"), "damp": Color("#716a5b"), "stone": Color("#74746e"),
	"timber": Color("#504338"), "red": Color("#774b3e"), "wood": Color("#71604d"),
	"shadow": Color("#252524"), "paper": Color("#bcad8b"), "iron": Color("#625951"),
}
var materials := {}
var sign_font := SystemFont.new()

func box(root: Node3D, center: Vector3, dimensions: Vector3, material: String,
		collision: bool = false, yaw: float = 0.0) -> void:
	var model := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh.material = materials[material]
	model.mesh = mesh
	model.position = center
	model.rotation.y = yaw
	adopt(root, model, root)
	if collision:
		var body := StaticBody3D.new()
		body.position = center
		body.rotation.y = yaw
		body.collision_mask = 0
		adopt(root, body, root)
		var shape := BoxShape3D.new()
		shape.size = dimensions
		var collider := CollisionShape3D.new()
		collider.shape = shape
		adopt(body, collider, root)

func place(root: Node3D, path: String, point: Vector3, yaw: float = 0.0, proportions := Vector3.ONE) -> Node3D:
	var instance := (load(path) as PackedScene).instantiate() as Node3D
	instance.position = point
	instance.rotation.y = yaw
	instance.scale = proportions
	adopt(root, instance, root)
	return instance

func plaque(root: Node3D, words: String, at: Vector3, yaw: float, width: float) -> void:
	var front := Basis(Vector3.UP, yaw) * Vector3(0, 0, .055)
	box(root, at, Vector3(width, .35, .09), "timber", false, yaw)
	var label := Label3D.new()
	label.text = words
	label.font = sign_font
	label.font_size = 31
	label.pixel_size = .006
	label.modulate = Color("#cdbb91")
	label.outline_size = 2
	label.position = at + front
	label.rotation.y = yaw
	adopt(root, label, root)

func lantern(root: Node3D, at: Vector3, energy: float, reach: float) -> void:
	place(root, ORIGINAL + "lantern.tscn", at, 0.0, Vector3(.78, .78, .78))
	var light := OmniLight3D.new()
	light.light_color = Color("#ffd4a0")
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.45
	light.position = at - Vector3(0, .19, 0)
	adopt(root, light, root)

func pier(root: Node3D, x: float, z: float, height: float, width: float = .27) -> void:
	box(root, Vector3(x,.11,z), Vector3(width+.15,.22,width+.16),"stone",true)
	box(root, Vector3(x,height/2.0+.07,z), Vector3(width,height-.14,width),"red",true)
	box(root, Vector3(x,height-.05,z), Vector3(width+.16,.14,width+.18),"timber")

func lattice(root: Node3D, x: float, y: float, z: float, width: float, shuttered: bool) -> void:
	box(root, Vector3(x,y,z), Vector3(width,.79,.088),"shadow")
	for i in range(7):
		var slat := x + (i-3) * width / 7.6
		box(root, Vector3(slat,y,z-.059), Vector3(.101 if shuttered else .045,.77,.052),"wood")
	for height: float in [-.41,0.0,.41]:
		box(root, Vector3(x,y+height,z-.085), Vector3(width+.07,.073,.096),"timber")
	if shuttered:
		box(root, Vector3(x-.34,y+.10,z-.132), Vector3(width*.65,.118,.088),"wood")

func watch_gate() -> Node3D:
	var root := Node3D.new()
	root.name = "NightWatchGate"
	for side: float in [-1.0,1.0]:
		for z: float in [-.79,.77]:
			pier(root,side*1.70,z,3.16,.31)
		box(root,Vector3(side*1.73,1.06,0),Vector3(.46,1.83,1.64),"damp")
		box(root,Vector3(side*1.66,3.54,0),Vector3(.27,1.12,1.81),"red")
	for z: float in [-.80,.77]:
		box(root,Vector3(0,3.06,z),Vector3(4.04,.30,.22),"timber")
		box(root,Vector3(0,3.37,z),Vector3(3.77,.56,.16),"red")
		box(root,Vector3(0,4.12,z),Vector3(3.91,.20,.22),"timber")
		for x: float in [-1.44,-.90,-.46,.46,.90,1.44]:
			box(root,Vector3(x,3.82,z),Vector3(.076,.46,.10),"wood")
	place(root,TEMPLE+"temple_gate_roof.tscn", Vector3(0,2.06,0),0.0,Vector3(.73,.72,.74))
	plaque(root,"归灯镇",Vector3(0,2.70,.93),0.0,1.48)
	lantern(root,Vector3(-1.26,2.61,1.03),.84,4.5)
	return root

func paper_workshop() -> Node3D:
	var root := Node3D.new()
	root.name = "PaperLanternWorkshop"
	box(root,Vector3(0,-.10,0),Vector3(5.20,.19,4.46),"stone",true)
	box(root,Vector3(0,-.098,-2.51),Vector3(4.97,.18,.62),"stone",true)
	for x: float in [-2.47,2.47]:
		box(root,Vector3(x,1.29,0),Vector3(.23,2.61,4.15),"lime",true)
		box(root,Vector3(x,.27,0),Vector3(.31,.52,4.18),"damp")
	for x: float in [-2.38,2.38]:
		for z: float in [-2.0,1.92]:
			pier(root,x,z,2.64)
	box(root,Vector3(0,1.25,1.96),Vector3(4.82,2.50,.24),"lime",true)
	box(root,Vector3(0,2.41,-1.96),Vector3(4.85,.41,.25),"timber")
	for side: float in [-1.0,1.0]:
		box(root,Vector3(side*1.59,.65,-1.94),Vector3(1.58,1.29,.23),"lime",true)
		box(root,Vector3(side*1.59,1.64,-1.94),Vector3(1.50,.77,.16),"damp",true)
		lattice(root,side*1.57,1.64,-2.05,1.42,side<0.0)
		box(root,Vector3(side*1.41,2.28,-2.17),Vector3(1.15,.14,.67),"wood")
	box(root,Vector3(0,2.72,0),Vector3(4.80,.30,3.80),"timber")
	for z: float in [-1.96,1.92]:
		box(root,Vector3(0,2.64,z),Vector3(5.07,.24,.29),"timber")
	for x: float in [-2.39,-1.47,-.56,.56,1.47,2.39]:
		box(root,Vector3(x,2.73,0),Vector3(.13,.20,4.36),"wood")
		box(root,Vector3(x,2.63,-2.08),Vector3(.24,.19,.43),"red")
	place(root,TEMPLE+"temple_gate_roof.tscn",Vector3(0,-.25,0),0.0,Vector3(.85,1.22,1))
	box(root,Vector3(.19,.79,.92),Vector3(1.73,.095,.79),"wood",true)
	for x: float in [-.49,.88]:
		for z: float in [.62,1.21]:
			box(root,Vector3(x,.39,z),Vector3(.11,.76,.11),"timber",true)
	place(root,ORIGINAL+"shelf.tscn",Vector3(-1.25,0,.91))
	place(root,ORIGINAL+"crate.tscn",Vector3(1.66,0,-1.14))
	for i in range(4):
		var x := -.38 + i * .33
		box(root,Vector3(x,.84,.89),Vector3(.21,.019,.36),"paper", false, .14*i)
	for x: float in [-1.60,-.90,.70,1.40]:
		box(root,Vector3(x,2.10,-1.10),Vector3(.028,.45,.025),"timber")
		place(root,ORIGINAL+"lantern.tscn",Vector3(x,1.87,-1.10),0.0,Vector3(.49,.56,.49))
	plaque(root,"纸扎铺",Vector3(0,2.30,-2.18),PI,1.47)
	lantern(root,Vector3(.64,1.93,-.09),.76,4.45)
	return root

func ferry_shelter() -> Node3D:
	var root := Node3D.new()
	root.name = "FerryWaitingShelter"
	for i in range(18):
		var x := -1.76 + i * .20
		box(root,Vector3(x,.08,0),Vector3(.187,.16,4.0),"wood")
	box(root,Vector3(0,-.034,0),Vector3(3.59,.11,3.98),"timber",true)
	for x: float in [-1.58,1.58]:
		for z: float in [-1.66,1.65]:
			box(root,Vector3(x,-.52,z),Vector3(.31,1.27,.29),"wood",true)
			pier(root,x,z,2.37)
	for z: float in [-1.73,1.74]:
		box(root,Vector3(0,2.30,z),Vector3(3.40,.22,.17),"red")
		box(root,Vector3(.73,.47,z),Vector3(1.83,.075,.27),"wood")
	for i in range(5):
		var z := -1.60 + .70 * i
		box(root,Vector3(1.59,.49,z),Vector3(.13,.98,.15),"wood")
	box(root,Vector3(1.59,.90,0),Vector3(.16,.17,3.76),"red",true)
	place(root,TEMPLE+"temple_gate_roof.tscn",Vector3(0,-.03,0),PI*.5,Vector3(.67,.98,.84))
	place(root,ORIGINAL+"prop_mooring_post.tscn",Vector3(1.72,-.07,2.10))
	place(root,ORIGINAL+"prop_woven_basket.tscn",Vector3(.48,.15,1.11))
	place(root,ORIGINAL+"prop_bamboo_fish_trap.tscn",Vector3(.52,.16,-1.07))
	plaque(root,"渡口",Vector3(-1.52,2.04,.14),-PI/2,1.10)
	lantern(root,Vector3(-1.43,2.0,-.80),.68,4.8)
	return root

func shuttered_house(two_floors: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "ShutteredTallHouse" if two_floors else "ShutteredSingleHouse"
	var roofline := 4.94 if two_floors else 2.47
	box(root,Vector3(0,.09,0),Vector3(4.18,.18,3.75),"stone",true)
	box(root,Vector3(0,roofline/2.0,0),Vector3(3.94,roofline,3.61),"lime",true)
	for x: float in [-1.87,1.87]:
		pier(root,x,-1.84,roofline,.25)
	for z: float in [-1.90,1.87]:
		for level in range(2 if two_floors else 1):
			box(root,Vector3(0,2.37+level*2.47,z),Vector3(3.96,.22,.14),"timber")
	box(root,Vector3(-.68,.97,-1.87),Vector3(.97,1.75,.14),"red")
	for i in range(6):
		box(root,Vector3(-1.09+i*.16,1.04,-1.96),Vector3(.092,1.76,.056),"wood")
	lattice(root,.82,1.53,-1.89,1.03,true)
	if two_floors:
		for x: float in [-.88,.88]:
			lattice(root,x,3.79,-1.87,1.28,true)
		box(root,Vector3(0,3.15,-2.08),Vector3(3.67,.13,.44),"wood")
	box(root,Vector3(0,roofline+.14,0),Vector3(3.93,.39,3.54),"timber")
	for z: float in [-1.88,1.88]:
		box(root,Vector3(0,roofline-.015,z),Vector3(4.05,.24,.24),"timber")
	for x: float in [-1.97,1.97]:
		box(root,Vector3(x,roofline-.015,0),Vector3(.22,.23,3.74),"timber")
	place(root,TEMPLE+"temple_gate_roof.tscn",Vector3(0,roofline-2.48,0),0.0,Vector3(.67,1.12,.83))
	return root

func add_canal_mist(layout: Node3D) -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(7.8, 20.0)
	var material := ShaderMaterial.new()
	material.shader = MIST
	material.set_shader_parameter("mist_color", Color(.35,.43,.49,.38))
	for at: Vector3 in [Vector3(7.8,-.39,-3.5),Vector3(8.0,-.41,-16.0),Vector3(7.65,-.35,-30.0)]:
		var patch := MeshInstance3D.new()
		patch.name = "CanalMist"
		patch.mesh = sheet
		patch.material_override = material
		patch.position = at
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		adopt(layout,patch,layout)

func install(root: Node3D, name: String) -> void:
	var status := pack(root, BUILDINGS + name + ".tscn")
	root.free()
	assert(status == OK)

func assemble() -> void:
	sign_font.font_names = PackedStringArray(["Noto Sans CJK SC","Microsoft YaHei","PingFang SC","Heiti SC"])
	for key: String in CANVAS:
		var material := StandardMaterial3D.new()
		material.albedo_color = CANVAS[key]
		material.roughness = .91
		materials[key] = material
	install(watch_gate(),"night_watch_gate")
	install(paper_workshop(),"paper_workshop")
	install(ferry_shelter(),"ferry_waiting_shelter")
	install(shuttered_house(true),"shuttered_tall_house")
	install(shuttered_house(false),"shuttered_single_house")
	var layout := Node3D.new()
	layout.name = "NightQuarter"
	place(layout, BUILDINGS+"night_watch_gate.tscn",Vector3(2.25,0,2.70))
	place(layout, BUILDINGS+"paper_workshop.tscn",Vector3(-9.15,0,.86))
	place(layout, ORIGINAL+"court_wall.tscn",Vector3(-12,0,-1.75),0.0,Vector3(.59,1,1))
	place(layout, ORIGINAL+"court_wall.tscn",Vector3(-8.12,0,-1.75),0.0,Vector3(.71,1,1))
	place(layout, BUILDINGS+"ferry_waiting_shelter.tscn",Vector3(4.96,0,-28.47))
	place(layout, BUILDINGS+"shuttered_tall_house.tscn",Vector3(19.38,0,8.34),PI*.5)
	place(layout, BUILDINGS+"shuttered_single_house.tscn",Vector3(22.14,0,12.57),PI*.5+.08)
	place(layout, ORIGINAL+"court_paving.tscn",Vector3(16.25,0,7.12))
	place(layout, ORIGINAL+"court_paving.tscn",Vector3(16.25,0,10.12))
	for x: float in [19.0,22.0,25.0]:
		for z: float in [12.0,15.0]:
			place(layout,ORIGINAL+"earth.tscn",Vector3(x,-.008,z))
	place(layout,ORIGINAL+"court_paving.tscn",Vector3(16.5,-.006,13.10))
	place(layout,ORIGINAL+"court_paving.tscn",Vector3(19.5,.003,13.10))
	place(layout, ORIGINAL+"prop_grain_sack.tscn",Vector3(16.93,0,8.94),.31)
	place(layout, ORIGINAL+"barrel.tscn",Vector3(17.04,0,6.88),.20)
	place(layout, ORIGINAL+"crate.tscn",Vector3(21.13,0,11.34),-.29)
	add_canal_mist(layout)
	var status := pack(layout, "res://scenes/town_night_quarter.tscn")
	layout.free()
	if status != OK:
		push_error("Cannot save town night quarter")
		quit(1)
		return
	print("Built five riverside buildings")
	quit()
