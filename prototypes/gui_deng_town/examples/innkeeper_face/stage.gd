extends Node3D
const Controller = preload("res://scripts/characters/innkeeper_expressions.gd")
const CAPTIONS := ["平静","迎客","狐疑","惊惧","悲戚","愠怒","诡笑"]
var driver := Controller.new()
var keeper := preload("res://assets/spirits/innkeeper/keeper.glb").instantiate()
var original := preload("res://assets/spirits/bridge-innkeeper.glb").instantiate()
var camera := Camera3D.new()
var hud := CanvasLayer.new()
var buttons: Array[Button] = []
var index := 0
var strength := 1.
var talking := false
var timer := 0.
var cycle := false
var interval := 0.
var speech_button: Button
var cycle_button: Button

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
	light(Vector3(-28,-32,0), "ffe0b6", 1.43)
	light(Vector3(-4,61,0), "9cc2e6", .38)
	light(Vector3(-22,138,0), "ffd89d", 1.75)
	for model in [keeper,original]:
		add_child(model)
		if DisplayServer.get_name()=="headless":
			continue
		for part in model.find_children("*","MeshInstance3D",true,false):
			for i in part.mesh.get_surface_count():
				var material: StandardMaterial3D = part.get_active_material(i).duplicate()
				material.metallic = 0.
				material.vertex_color_use_as_albedo = bool(part.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR)
				part.set_surface_override_material(i,material)
	keeper.scale=Vector3.ONE/1.72
	keeper.position.y=-.5
	original.hide()
	add_child(driver)
	if not driver.bind(keeper.find_child("InnkeeperFace",true,false)):
		push_error("Missing keeper expression channels")
		return
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = .297
	camera.position = Vector3(-.064,.371,1.)
	add_child(camera)
	add_child(hud)
	build_menu()
	select(0)

func light(angles: Vector3, tint: String, energy: float):
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = angles
	sun.light_color = Color(tint)
	sun.light_energy = energy

func label_at(value: String, y: float, size: int, tint: String):
	var item := Label.new()
	hud.add_child(item)
	item.position = Vector2(64,y)
	item.text = value
	var font := SystemFont.new()
	font.font_names = ["Noto Serif CJK SC","Songti SC","SimSun"]
	item.add_theme_font_override("font",font)
	item.add_theme_font_size_override("font_size",size)
	item.modulate = Color(tint)

func button(title: String, x: int, y: int, width: int, callback: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.position = Vector2(x,y)
	b.size = Vector2(width,48)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(callback)
	var font := SystemFont.new()
	font.font_names = ["Noto Sans CJK SC","Microsoft YaHei","PingFang SC"]
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",20)
	for state in ["normal","hover","pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("22353c") if state=="normal" else Color("46504c")
		box.set_corner_radius_all(4)
		b.add_theme_stylebox_override(state,box)
	hud.add_child(b)
	return b

func build_menu():
	label_at("归 灯 镇    /    人 物 试 装",60,19,"d9b782")
	label_at("桥头掌柜",101,46,"f5e7cf")
	label_at("表情",195,18,"d9b782")
	for i in CAPTIONS.size():
		buttons.append(button("%d   %s"%[i+1,CAPTIONS[i]],64+144*(i%2),240+58*(i/2),134,select.bind(i)))
	button("单次眨眼",208,414,134,driver.blink)
	label_at("表情强度",491,18,"d9b782")
	var slider := HSlider.new()
	slider.position = Vector2(64,537)
	slider.size = Vector2(278,28)
	slider.max_value = 1.
	slider.step = .01
	slider.value = strength
	slider.value_changed.connect(adjust)
	hud.add_child(slider)
	speech_button = button("模拟说话",64,597,134,toggle_voice)
	cycle_button = button("自动演示",208,597,134,toggle_cycle)
	label_at("拖动旋转  ·  滚轮缩放",683,17,"bbcbc9")
	label_at("按住 Tab 对照原模型",717,17,"bbcbc9")

func adjust(value: float):
	strength = value
	driver.set_expression(Controller.PRESETS.keys()[index],strength,.1)

func select(i: int):
	index = i
	interval = 0.
	driver.set_expression(Controller.PRESETS.keys()[i],strength,.46)
	for j in buttons.size():
		buttons[j].modulate = Color("ffc67b") if j==index else Color.WHITE

func toggle_voice():
	talking = not talking
	speech_button.text = "停止说话" if talking else "模拟说话"

func toggle_cycle():
	cycle = not cycle
	interval = 0.
	cycle_button.text = "暂停演示" if cycle else "自动演示"

func _process(delta):
	timer += delta
	interval += delta
	if cycle and interval >= 2.5:
		select((index+1)%CAPTIONS.size())
	driver.speech = maxf(0.,.39+.36*sin(timer*17.)+.25*sin(timer*9.)) if talking else 0.
	original.visible = Input.is_key_pressed(KEY_TAB)
	keeper.visible = not original.visible

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode>=KEY_1 and event.keycode<=KEY_7:
			select(event.keycode-KEY_1)
		if event.keycode==KEY_SPACE:
			toggle_voice()
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		keeper.rotate_y(event.relative.x*.008)
		original.rotation = keeper.rotation
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			camera.size = clampf(camera.size+(-.02 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .02),.24,.6)
			camera.position.x = -.215*camera.size
