extends Node3D
var readout:=Label.new()
var hold:=false

func _ready():
	var ui:=CanvasLayer.new()
	add_child(ui)
	ui.add_child(readout)
	readout.position=Vector2(18,16)
	readout.add_theme_constant_override("outline_size",5)
	readout.add_theme_color_override("font_outline_color",Color("162330"))
	if has_node("River"):return
	for i in 3:
		var ball:=MeshInstance3D.new()
		ball.mesh=SphereMesh.new()
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color("a7acaa")
		mat.metallic=1. if i==2 else 0.
		mat.roughness=[.9,.38,.09][i]
		ball.material_override=mat
		ball.position=Vector3((i-1)*1.25,0,-3.)
		add_child(ball)

func _process(_delta:float):
	var s=$Sky
	if hold:s.apply_at(s.hour)
	var minutes=floori(s.hour*60.)
	readout.text="%02d:%02d   %s   %s   %s   雨量 %.2f   %s\n1–4 时段   R 晴雨   F 冻云   T 停时   H 环境图   M 月相   L 闪电   C 档位"%[
		minutes/60,minutes%60,["兼容","轻量","标准"][s.quality],s.status,s.source,
		s._material.get_shader_parameter("rain"),"相位冻结" if s.frozen else "随风"]

func _unhandled_input(event:InputEvent):
	if not event.is_pressed() or event.is_echo():return
	var keys=[KEY_1,KEY_2,KEY_3,KEY_4,KEY_R,KEY_SPACE,KEY_F,KEY_T,KEY_H,KEY_M,KEY_L,KEY_C]
	var pads=[JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_Y,JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_B,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_RIGHT_STICK,JOY_BUTTON_LEFT_STICK]
	var index=-1
	if event is InputEventKey:index=keys.find(event.keycode)
	if event is InputEventJoypadButton:index=pads.find(event.button_index)
	var s=$Sky
	match index:
		0,1,2,3:s.hour=[6.+1./3.,12.,17.5,0.][index]
		4:
			if has_node("Weather"):$Weather.target_rain=1.-$Weather.target_rain
			else:s.rain=1.-s.rain
		5:s.cycle_seconds=120. if s.cycle_seconds<60. else 24.
		6:s.frozen=not s.frozen
		7:
			hold=not hold
			s.autonomous=not hold
		8:s.hdri_enabled=not s.hdri_enabled
		9:s.moon_phase=fposmod(s.moon_phase+.25,1.)
		10:
			s.single_preview=not s.lightning or s.single_preview
			s.lightning=true
			s.strike()
		11:s.choose((s.quality+1)%3)
		_:return
	s.apply_at(s.hour)
