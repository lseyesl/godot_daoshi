extends Node3D
## A self-contained fitting stage. Assets belong to the example, not the plugin.
const PROFILES = [preload("res://characters/shen_zhao.tres"),preload("res://characters/innkeeper.tres"),
	preload("res://characters/ferry_worker.tres"),preload("res://characters/paper_artisan.tres"),
	preload("res://characters/temple_keeper.tres")]
const NAMES = ["沈照","桥头掌柜","渡口船工","纸扎女匠","旧寺守殿人"]
const MODES = ["idle","walk","run","jump","reach"]
const ACTIONS = ["静立","行走","跑动","跳跃","伸手 / 注视"]
var actor := preload("res://addons/character_system/visual.gd").new()
var label := Label.new()
const Sets = preload("res://characters/combinations.gd")
var motion_index := 0
var index := 0
var mode := 1
var token := MeshInstance3D.new()
var camera := Camera3D.new()
var hud := CanvasLayer.new()

func _ready():
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("18282e")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("d0dfeb")
	env.environment.ambient_light_energy = .67
	add_child(env)
	for key in [true,false]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-42,143,0) if key else Vector3(-23,-26,0)
		light.light_color = Color("ffe5c5") if key else Color("b1d4f4")
		light.light_energy = 1.42 if key else .82
		light.shadow_enabled = key
		add_child(light)
	for i in 3:
		var stage := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 1.04-i*.03
		disc.bottom_radius = disc.top_radius
		disc.radial_segments = 32
		disc.height = [.09,.012,.025][i]
		stage.mesh = disc
		stage.position.y = [-.082,-.031,-.0125][i]
		stage.material_override = StandardMaterial3D.new()
		stage.material_override.albedo_color = Color(["26353a","bb8848","495557"][i])
		add_child(stage)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.39
	add_child(camera)
	camera.position = Vector3(-.7,1.65,4.)
	camera.look_at(Vector3(-.7,.8,0))
	add_child(actor)
	actor.rotation.y = -.38
	token.mesh = BoxMesh.new()
	token.mesh.size = Vector3(.086,.164,.024)
	token.material_override = StandardMaterial3D.new()
	token.material_override.albedo_color = Color("dca246")
	add_child(hud)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Noto Sans CJK SC","Microsoft YaHei","PingFang SC"])
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",25)
	label.add_theme_color_override("font_color",Color("f2e1bf"))
	hud.add_child(label)
	label.position = Vector2(62,96)
	select(0)
	actor.attach_item("left_hand",token)
	token.hide()

func select(which:int):
	index = wrapi(which,0,PROFILES.size())
	var choice = PROFILES[index].duplicate()
	choice.auto_fit = true
	choice.motion = Sets.MOTIONS[motion_index]
	if not actor.switch_profile(choice):
		label.text = str(actor.report)
		return
	update_mode(false)

func update_mode(restart:=true):
	actor.reach_hand("left",Vector3.ZERO,0.)
	actor.look_at_target(Vector3.ZERO,0.)
	token.visible = mode==4
	if mode==4:
		actor.play_action("idle",0.,1.,true)
		actor.animation.pause()
		var target := actor.to_global(Vector3(.38,actor.settings.camera_height,.31))
		actor.reach_hand("left",target)
		actor.look_at_target(target,.45)
	else:
		actor.play_action(MODES[mode],0.,1.,restart)
	label.text = "归灯镇    /    角色试装\n\n%02d     %s\n%s   ·   %d 根骨骼\n%.2f m    /    %d 三角面\n%s\n\n←  →    切换人物\n↑  ↓    切换动作\nM / Y    切换动作库\n空格    暂停或继续\n拖动    旋转人物"%[index+1,NAMES[index],ACTIONS[mode],actor.report.bones,actor.metrics.height,actor.metrics.triangles,["A    沈照原版","B    女匠短步"][motion_index]]

func _unhandled_input(event):
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		actor.rotate_y(event.relative.x*.009)
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_M) or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_Y):
		motion_index = 1-motion_index
		select(index)
	elif event.is_action_pressed("ui_left"):select(index-1)
	elif event.is_action_pressed("ui_right"):select(index+1)
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		mode = wrapi(mode+(1 if event.is_action_pressed("ui_down") else -1),0,MODES.size())
		update_mode()
	elif event.is_action_pressed("ui_accept") and mode in [1,2,3]:
		if actor.animation.is_playing():actor.animation.pause()
		else:actor.animation.play()
