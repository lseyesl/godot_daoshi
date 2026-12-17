extends Node
## A separate playable root. The host supplies its own game bindings.
@export var location:PackedScene
@export var session_seed:=1729
var stage
var controls=CanvasLayer.new()
var tools=VBoxContainer.new()
var status=Label.new()
var previous_mouse:int
var sections=TabContainer.new()

func _ready():
	previous_mouse=Input.mouse_mode
	process_priority=100
	process_physics_priority=100
	controls.layer=100
	add_child(controls)
	var panel=PanelContainer.new()
	controls.add_child(panel)
	panel.position=Vector2(16,16)
	panel.custom_minimum_size=Vector2(352,0)
	var style=StyleBoxFlat.new()
	style.bg_color=Color("101c20ed")
	style.set_corner_radius_all(8)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel",style)
	panel.add_child(tools)
	var title=Label.new()
	title.text="归灯   /   DIRECTOR     ·     01"
	title.add_theme_color_override("font_color",Color("eac78e"))
	tools.add_child(title)
	tools.add_child(sections)
	var session=tab("现场")
	button(session,"重置现场",reset_stage)
	button(session,"退出拍摄",exit_session)
	tools.add_child(status)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.x=318
	status.add_theme_color_override("font_color",Color("9ccabf"))
	build_tools()
	reset_stage()

func tab(title):
	var box=VBoxContainer.new()
	box.name=title
	sections.add_child(box)
	return box

func button(parent,title,callback):
	var b=Button.new()
	b.text=title
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func reset_stage():
	if stage:
		remove_child(stage)
		stage.free()
		stage=null
	if not location:
		status.text="请选择拍摄场景"
		return
	seed(session_seed)
	stage=location.instantiate()
	stage.set_meta("director_session",true)
	prepare_stage()
	add_child(stage)
	stage_ready()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	status.text="独立拍摄   ·   F9 面板   ·   种子 %d"%session_seed

func exit_session():
	if get_tree().current_scene==self:get_tree().quit()
	else:queue_free()

func _exit_tree():
	Input.mouse_mode=previous_mouse

func build_tools():pass
func prepare_stage():pass
func stage_ready():pass
