extends Node3D

const HOURS := [14.,17.45,0.]
const VIEWS := [
	[Vector3(8.6,1.25,-44.6),Vector3(7,2.87,-28),45.],
	[Vector3(8.5,2.1,-22.6),Vector3(1,3.54,-31),53.],
	[Vector3(7,1.65,-37),Vector3(12,3,-33),65.],
	[Vector3(-3,1.62,-26),Vector3(2,1.24,-25.7),68.]
]
@export var stylized := true
var town
var camera := Camera3D.new()
var grove := RiverGrove.new()
var layers := []
var lamps := []
var view := 0
var breeze := true

class RiverGrove extends "res://scripts/world/masters/catalog.gd":
	var packs := {}
	func _show_level(tree: MeshInstance3D, _base: ArrayMesh, level: int):
		var kind:int = tree.get_meta("master_kind")
		if not packs.has(kind):
			packs[kind] = preload("trees/library.gd").levels(kind)
		super._show_level(tree,packs[kind][level],level)

func _ready():
	town = preload("res://scenes/main.tscn").instantiate()
	add_child(town)
	town.process_mode = PROCESS_MODE_DISABLED
	town.player.hide()
	for layer in town.find_children("*","CanvasLayer",true,false):
		layer.visible = false
	town.sky.frozen = true
	town.sky.reset_phase()
	for bank in town.ambience_driver.banks:
		bank.frozen = true
		bank.reset_phase()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_child(camera)
	camera.current = true
	add_child(grove)
	set_view(0)
	if stylized:
		for tree in town.tree_lod.grove._trees:
			if tree.get_meta("master_kind")==2 and tree.global_position.distance_to(Vector3(1,0,-31)) < 1.:
				tree.hide()
				town.tree_lod.grove._trees.erase(tree)
				break
		add_child(preload("bank.gd").new())
		grove.plant(2,Transform3D(Basis.from_scale(Vector3(.92,.92,.68)),Vector3(1,-.12,-31)))
		grove.plant(0,Transform3D(Basis(Vector3.UP,3.38).scaled(Vector3.ONE*.81),Vector3(12.24,1.06,-33.7)))
		layers = [preload("surfaces/palette.gd").new(),preload("water/river.gd").new()]
		for layer in layers:
			add_child(layer)
			layer.setup(town)
		lantern(Vector3(3.47,1.73,-33.28),1.)
		lantern(Vector3(11.41,1.58,-35.25),-1.)
	set_time(0)

func set_view(index:int):
	view = index
	camera.position = VIEWS[index][0]
	camera.look_at(VIEWS[index][1])
	camera.fov = VIEWS[index][2]
	town.player.position = camera.position - Vector3.UP*1.6
	town.tree_lod.update_view(camera.position)
	grove.update_view(camera.position)

func _process(_delta):
	town.tree_lod.update_view(camera.position)

func set_time(index:int):
	var hour:float = HOURS[index]
	town.clock.hour = hour
	town.set_apparitions_night(town.clock.is_night())
	town.update_hillside_lighting()
	if not stylized: return
	for layer in layers: layer.set_hour(hour)
	var glow:float = [0.,.88,1.45][index]
	for lamp in lamps:
		lamp.visible = glow > 0.
		lamp.light_energy = glow
	var p:Vector3 = lamps[0].position
	layers[1].surface.set_shader_parameter("lantern",Vector4(p.x,p.y,p.z,glow))
	var key:DirectionalLight3D = town.sky.key
	key.rotation_degrees = Vector3([-46,-19,-35][index],127,0)
	key.light_energy = [.82,.84,.3][index]
	key.light_color = [Color("fff1cd"),Color("ffad61"),Color("99caff")][index]
	key.shadow_opacity = .72
	var env:Environment = town.town_environment
	env.ambient_light_color = [Color("bbd4de"),Color("a194ae"),Color("809ecc")][index]
	env.ambient_light_energy = [.49,.41,.20][index]
	env.fog_density = [.010,.013,.017][index]
	env.fog_light_color = [Color("9ebac5"),Color("b98372"),Color("284569")][index]
	env.tonemap_exposure = [.85,.83,1.0][index]
	town.sky._material.set_shader_parameter("horizon",env.fog_light_color)
	town.sky._material.set_shader_parameter("zenith",env.fog_light_color.darkened(.36))

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1,KEY_2,KEY_3: set_time(event.keycode-KEY_1)
			KEY_TAB: set_view((view+1)%VIEWS.size())
			KEY_SPACE:
				breeze = not breeze
				grove.strength(.8 if breeze else 0.)
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		camera.rotation.y -= event.relative.x*.004
		camera.rotation.x = clampf(camera.rotation.x-event.relative.y*.004,-1.5,1.5)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: camera.translate_object_local(Vector3.FORWARD)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: camera.translate_object_local(Vector3.BACK)

func lantern(point:Vector3, direction:float):
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("4d3324")
	for vertical in [true,false]:
		var frame := MeshInstance3D.new()
		var beam := BoxMesh.new()
		beam.size = Vector3(.11,3.,.11) if vertical else Vector3(.89,.08,.09)
		frame.mesh = beam
		frame.material_override = wood
		frame.position = point+Vector3(-.46*direction,-1.18,0) if vertical else point+Vector3(-.2*direction,.16,0)
		add_child(frame)
	var lamp := preload("res://scenes/parts/props/lantern.tscn").instantiate()
	lamp.position = point
	lamp.scale = Vector3.ONE*1.22
	add_child(lamp)
	var pool := OmniLight3D.new()
	pool.position = point-Vector3.UP*.23
	pool.light_color = Color("ff943b")
	pool.omni_range = 4.4
	add_child(pool)
	lamps.append(pool)
