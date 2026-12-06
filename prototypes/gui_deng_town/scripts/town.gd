extends Node3D

const PLAYER := preload("res://scripts/player.gd")
const LANTERN := preload("res://scenes/parts/lantern.tscn")
const TOWN_SKY := Color("#202e3d")
const TOWN_AMBIENT_ENERGY := .165
const TOWN_MOON_ENERGY := .23
const TOWN_FOG_DENSITY := .020
const TOWN_FOG := Color("#374956")
const TOWN_AMBIENT := Color("#9fb7c8")
const HILLSIDE_SKY := Color("#192431")
const HILLSIDE_FOG := Color("#2d414a")
const HILLSIDE_AMBIENT := Color("#8ea6b6")
const ITEMS := {"ledger":"账簿","letter":"字条","old_lantern":"旧灯笼"}

@onready var town: Node3D = $Town
@onready var markers: Node3D = $Town/Markers
@onready var hillside = $Town/TempleHillside
@onready var apparitions: Node3D = $Apparitions
var player: CharacterBody3D
var item_nodes: Dictionary = {}
var found: Dictionary = {}
var hanging_lantern: Node3D
var ritual_done := false
var prompt := Label.new()
var journal := Label.new()
var controls := Label.new()
var target: String
var using_gamepad := false
var town_environment: Environment
var moon: DirectionalLight3D
var hillside_night := 0.0
var creek_mist := 0.0

func _ready() -> void:
	batch_static_visuals()
	light_town()
	for node: Node3D in get_tree().get_nodes_in_group("town_collectible"):
		item_nodes[node.get_meta("collect")]=node
	player=PLAYER.new()
	player.name="Player"
	player.position=markers.get_node("spawn").position
	player.spawn=player.position
	add_child(player)
	using_gamepad = not Input.get_connected_joypads().is_empty()
	Input.joy_connection_changed.connect(on_joy_connection_changed)
	make_hud()
	refresh_journal()
	if not DisplayServer.get_name()=="headless":
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func batch_static_visuals() -> void:
	# Keep editable part instances and collisions. Batch repeated static visuals at runtime.
	var cells := {}
	for model: MeshInstance3D in town.find_children("Visual","MeshInstance3D",true,false):
		var part := model.get_parent() as Node3D
		if part.is_in_group("town_collectible") or not part.has_meta("module_id"):
			continue
		var point := model.global_position
		var key := "%s_%d_%d" % [part.get_meta("module_id"),floori(point.x/18.0),floori(point.z/18.0)]
		if not cells.has(key):
			cells[key]=[]
		cells[key].append(model)
	var batches := Node3D.new()
	batches.name="StaticVisualBatches"
	add_child(batches)
	for key: String in cells:
		var visuals: Array=cells[key]
		if visuals.size()<2:
			continue
		var multi := MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=visuals[0].mesh
		multi.instance_count=visuals.size()
		var drawing := MultiMeshInstance3D.new()
		drawing.name=key
		drawing.multimesh=multi
		batches.add_child(drawing)
		for i in range(visuals.size()):
			multi.set_instance_transform(i,batches.global_transform.affine_inverse()*visuals[i].global_transform)
			visuals[i].hide()

func light_town() -> void:
	var atmosphere := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode=Environment.BG_COLOR
	settings.background_color=TOWN_SKY
	settings.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color=TOWN_AMBIENT
	settings.ambient_light_energy=TOWN_AMBIENT_ENERGY
	settings.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	settings.fog_enabled=true
	settings.fog_light_color=TOWN_FOG
	settings.fog_density=TOWN_FOG_DENSITY
	settings.fog_sky_affect=.32
	town_environment=settings
	atmosphere.environment=settings
	add_child(atmosphere)
	moon=DirectionalLight3D.new()
	moon.rotation_degrees=Vector3(-51,-36,0)
	moon.light_color=Color("#b5c6e5")
	moon.light_energy=TOWN_MOON_ENERGY
	moon.shadow_enabled=true
	moon.directional_shadow_max_distance=42
	add_child(moon)
	point_light(Vector3(.95,2.16,-8.5),Color("#ffc272"),1.9,5.5)
	point_light(Vector3(-2.35,2.50,-8.5),Color("#e49856"),1.1,5)
	point_light(Vector3(-8.26,1.54,-11.48),Color("#efc080"),.56,2.4)
	point_light(Vector3(-3.82,1.95,-2.85),Color("#8dabc1"),.39,5.2)
	point_light(Vector3(3.40,1.23,-21.05),Color("#9dbacb"),.54,6.8)
	point_light(Vector3(10.64,1.65,-22.8),Color("#7392aa"),.38,5.5)

func update_hillside_lighting() -> void:
	hillside.update_ambience(player.global_position)
	# Darken gradually after leaving the east bank. Fog pools lower down by the creek.
	var east := player.global_position.x
	var night := smoothstep(20.0, 33.0, east)
	var valley := night * (1.0 - smoothstep(5.0, 20.0, absf(east - 40.0)))
	if is_equal_approx(night, hillside_night) and is_equal_approx(valley, creek_mist):
		return
	hillside_night = night
	creek_mist = valley
	town_environment.background_color = TOWN_SKY.lerp(HILLSIDE_SKY, night)
	town_environment.fog_light_color = TOWN_FOG.lerp(HILLSIDE_FOG, night)
	town_environment.fog_density = lerpf(TOWN_FOG_DENSITY, .023, night) + .012 * valley
	town_environment.ambient_light_color = TOWN_AMBIENT.lerp(HILLSIDE_AMBIENT, night)
	town_environment.ambient_light_energy = lerpf(TOWN_AMBIENT_ENERGY, .145, night)
	moon.light_energy = lerpf(TOWN_MOON_ENERGY, .16, night)

func point_light(at: Vector3, color: Color, energy: float, distance: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color=color
	light.light_energy=energy
	light.omni_range=distance
	light.omni_attenuation=1.35
	light.position=at
	add_child(light)
	return light

func make_hud() -> void:
	var hud:=CanvasLayer.new()
	add_child(hud)
	var font:=SystemFont.new()
	font.font_names=PackedStringArray(["Noto Sans CJK SC","Microsoft YaHei","PingFang SC","Heiti SC"])
	for label: Label in [journal,controls,prompt]:
		label.add_theme_font_override("font",font)
		label.add_theme_color_override("font_color",Color("#ece2cc"))
		label.add_theme_color_override("font_outline_color",Color("#171c20"))
		label.add_theme_constant_override("outline_size",7)
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		hud.add_child(label)
	journal.position=Vector2(24,18)
	journal.add_theme_font_size_override("font_size",24)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	controls.offset_left=24
	controls.offset_top=-36
	refresh_controls()
	controls.add_theme_font_size_override("font_size",16)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	prompt.offset_top=-125
	prompt.offset_bottom=-76
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size",23)

func refresh_controls() -> void:
	if using_gamepad:
		controls.text = "左摇杆 移动    右摇杆 镜头    LB 跑    A 跳    X 调查    View 重置"
	else:
		controls.text = "WASD 移动    Shift 跑    Space 跳    E 调查    R 重置    Esc 释放鼠标"

func set_using_gamepad(active: bool) -> void:
	if using_gamepad != active:
		using_gamepad = active
		refresh_controls()

func on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected and Input.get_connected_joypads().is_empty():
		set_using_gamepad(false)

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		set_using_gamepad(true)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.24:
		set_using_gamepad(true)
	elif event is InputEventKey and event.pressed:
		set_using_gamepad(false)
	elif event is InputEventMouseButton and event.pressed:
		set_using_gamepad(false)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.relative.length_squared() >= 1.0:
			set_using_gamepad(false)

func refresh_journal() -> void:
	if ritual_done:
		journal.text="归灯镇\n桥头的灯已挂起"
	else:
		var objective := "调查客栈和后院" if found.size()<ITEMS.size() else "去桥头挂灯"
		journal.text="归灯镇\n%s  %d/%d" % [objective,found.size(),ITEMS.size()]

func visible_from_player(at: Vector3) -> bool:
	var origin: Vector3=player.global_position+Vector3.UP*1.16
	if origin.distance_to(at)>2.0:
		return false
	var ray:=PhysicsRayQueryParameters3D.create(origin,at,1)
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or hit.position.distance_to(at)<.12

func choose_target() -> String:
	var nearest := ""
	var best := 2.0
	for key: String in item_nodes:
		if found.has(key):
			continue
		var at: Vector3=item_nodes[key].global_position+Vector3.UP*.09
		var distance: float=player.global_position.distance_to(at)
		if distance<best and visible_from_player(at):
			nearest=key
			best=distance
	var hook: Vector3=markers.get_node("ritual_hook").global_position
	if not ritual_done and player.global_position.distance_to(Vector3(hook.x,0,hook.z))<1.6:
		if visible_from_player(Vector3(hook.x,1.55,hook.z)):
			nearest="hook"
	return nearest

func interact(key: String) -> void:
	if ITEMS.has(key):
		found[key]=true
		item_nodes[key].hide()
	elif key=="hook" and found.size()==ITEMS.size() and not ritual_done:
		hanging_lantern=LANTERN.instantiate()
		hanging_lantern.position=markers.get_node("ritual_hook").position
		add_child(hanging_lantern)
		point_light(hanging_lantern.position-Vector3.UP*.22,Color("#ffd082"),2.15,5.3)
		ritual_done=true
	refresh_journal()

func _physics_process(delta: float) -> void:
	update_hillside_lighting()
	for apparition in apparitions.get_children():
		apparition.advance(player.global_position, player.camera, delta)
	target=choose_target()
	var interact_button := "X" if using_gamepad else "E"
	if target=="hook":
		prompt.text=interact_button + "  挂灯" if found.size()==ITEMS.size() else "找到客栈和后院的三件线索后再回来"
	elif ITEMS.has(target):
		prompt.text=interact_button + "  调查" + ITEMS[target]
	else:
		prompt.text=""
	if Input.is_action_just_pressed("interact"):
		interact(target)
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed("ui_cancel"):
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
