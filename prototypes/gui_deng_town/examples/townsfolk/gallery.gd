extends Node3D
## Side-by-side identity and expression review. Independent of the campaign.
const Driver = preload("res://scripts/characters/innkeeper_expressions.gd")
const Resident = preload("res://scripts/characters/resident.gd")
const IDS = Resident.IDS
var clip_index := 0
const ACTIONS=["职业待机","步行","跑步","弯腰","抬手","转身","坐姿"]
const TITLES := ["书生","郎中","屠夫","老妪","商贩","绣娘"]
const EXPRESSIONS := ["平静","迎客","狐疑","惊惧","悲戚","愠怒","诡笑"]
var actors: Array[Node3D] = []
var drivers: Array[Node] = []
var look_at_y: Array[float] = []
var paint := {}
var camera := Camera3D.new()
var hud := CanvasLayer.new()
var caption := Label.new()
var hints := Label.new()
var labels: Array[Label] = []
var selected := -1
var expression := 0
var plain := false
var voice := false
var time := 0.0

func light(angles: Vector3, tint: String, energy: float):
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = angles
	sun.light_color = Color(tint)
	sun.light_energy = energy
	add_child(sun)

func text_line(item: Label, size: int, color: String):
	hud.add_child(item)
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.add_theme_font_size_override("font_size",size)
	item.modulate = Color(color)

func _ready():
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("14232a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9c7d4")
	env.ambient_light_energy = .39
	world.environment = env
	add_child(world)
	light(Vector3(-28,-32,0),"ffe0b6",1.43)
	light(Vector3(-4,61,0),"9cc2e6",.38)
	light(Vector3(-22,138,0),"ffd89d",1.75)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(camera)
	add_child(hud)
	text_line(caption,25,"efc88e")
	text_line(hints,16,"b5c9c8")
	for i in IDS.size():
		var actor := Resident.new()
		add_child(actor)
		actor.setup(IDS[i])
		actor.perform("Trade",0.)
		actors.append(actor)
		drivers.append(actor.driver)
		for part in actor.model.find_children("*","MeshInstance3D",true,false):
			var surfaces: Array = []
			for j in part.mesh.get_surface_count():
				surfaces.append(part.get_active_material(j))
			paint[part] = surfaces
		var rig: Skeleton3D = actor.visual.skeleton
		var pivot := (rig.global_transform*rig.get_bone_global_rest(rig.find_bone("head"))).origin
		look_at_y.append(pivot.y + .048)
		var label := Label.new()
		text_line(label,20,"e2d4b7")
		label.text = TITLES[i]
		labels.append(label)
	get_viewport().size_changed.connect(layout)
	layout()

func layout():
	var size := get_viewport().get_visible_rect().size
	var overview := selected < 0
	camera.size = maxf(1.53,3.34*size.y/size.x) if overview else maxf(.345,.35*size.y/size.x)
	camera.position = Vector3(0,.054 if overview else look_at_y[selected],2)
	for i in actors.size():
		actors[i].visible = overview or selected==i
		actors[i].position.x = (i-2.5)*.55 if overview else 0.
		labels[i].visible = overview
		labels[i].size.x = 92
		labels[i].position = camera.unproject_position(Vector3(actors[i].position.x,-.515,0))-Vector2(46,0)
	caption.size.x = size.x
	caption.position.y = 14
	caption.text = ("归灯镇  ·  市井人物" if overview else TITLES[selected])+"     /     "+EXPRESSIONS[expression]
	hints.size.x = size.x
	hints.position.y = size.y-40
	hints.text = "A 动作（%s）   W 走动/待机    ← → 近景    Esc 全员    1–7 表情    B 眨眼    空格 说话    Tab 素模    拖动旋转    R 复位" % ACTIONS[clip_index]

func plain_mode(enable: bool):
	plain = enable
	var clay := StandardMaterial3D.new()
	clay.albedo_color = Color("bcb4a7")
	clay.roughness = 1.0
	for part in paint:
		part.visible = not enable or not part.name.begins_with("Costume_") or part.name=="Costume_scholar"
		for j in paint[part].size():
			part.set_surface_override_material(j,clay if enable else paint[part][j])

func _process(delta):
	time += delta
	for d in drivers:
		d.speech = .44+.38*sin(time*14.) if voice else 0.

func _unhandled_input(event):
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		for actor in actors:
			actor.rotate_y(event.relative.x*.008)
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_A,KEY_W:
			if event.keycode==KEY_A:
				clip_index=(clip_index+1)%Resident.CLIPS.size()
			else:
				clip_index=0 if clip_index==1 else 1
			for actor in actors: actor.perform(Resident.CLIPS[clip_index])
		KEY_LEFT: selected = posmod(maxi(0,selected)-1,actors.size())
		KEY_RIGHT: selected = (selected+1)%actors.size()
		KEY_ESCAPE: selected = -1
		KEY_TAB: plain_mode(not plain)
		KEY_B:
			for d in drivers: d.blink()
		KEY_SPACE: voice = not voice
		KEY_R:
			clip_index = 0
			for actor in actors: actor.perform("Trade",0.)
			expression = 0
			voice = false
			plain_mode(false)
			for actor in actors: actor.rotation.y = 0.
			for d in drivers: d.reset()
		_:
			if event.keycode >= KEY_1 and event.keycode <= KEY_7:
				expression = event.keycode-KEY_1
				for d in drivers:
					d.set_expression(Driver.PRESETS.keys()[expression],1.,.35)
	layout()
