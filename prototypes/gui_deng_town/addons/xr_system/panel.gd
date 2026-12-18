extends Node
## The book and its pointer use a dedicated layer outside town collision masks.
signal dismiss
var armed:=false
const UI_LAYER=1<<28
var screen=preload("res://addons/xr_system/screen.tscn").instantiate()
var pointer=preload("res://addons/godot-xr-tools/functions/function_pointer.tscn").instantiate()
var close:=Button.new()

func install(rig,hud:CanvasLayer):
	process_mode=Node.PROCESS_MODE_ALWAYS
	screen.process_mode=Node.PROCESS_MODE_ALWAYS
	screen.input_keyboard=false
	screen.viewport_size=Vector2(1280,800)
	screen.screen_size=Vector2(1.984,1.24)
	screen.collision_layer=UI_LAYER
	screen.update_mode=screen.UpdateMode.UPDATE_ALWAYS
	var paper=StandardMaterial3D.new()
	paper.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	paper.no_depth_test=true
	paper.render_priority=105
	screen.material=paper
	rig.head.add_child(screen)
	screen.position.z=-1.65
	screen.get_node("Screen").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hud.reparent(screen.get_node("Viewport"),false)
	close.text="合上手记"
	close.position=Vector2(520,657)
	close.size=Vector2(240,56)
	close.focus_mode=Control.FOCUS_NONE
	close.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.pointer_event.connect(on_pointer)
	close.add_theme_font_size_override("font_size",24)
	hud.add_child(close)
	pointer.process_mode=Node.PROCESS_MODE_ALWAYS
	pointer.collision_mask=UI_LAYER
	pointer.suppress_mask=0
	var ink=paper.duplicate()
	ink.render_priority=112
	ink.albedo_color=Color("efc386")
	pointer.laser_material=ink
	pointer.laser_hit_material=ink
	pointer.target_material=ink
	pointer.laser_length=pointer.LaserLength.COLLIDE
	pointer.distance=3.
	pointer.show_target=true
	pointer.y_offset=0.
	pointer.hand_offset_mode=4
	rig.hands[1].add_child(pointer)
	set_open(false)

func set_open(value:bool):
	armed=false
	close.visible=value
	pointer.visible=value
	pointer.enabled=value
	screen.enabled=value

func on_pointer(event:XRToolsPointerEvent):
	if not close.visible:return
	var pos=screen.get_node("StaticBody3D").global_to_viewport(event.position)
	var over=close.get_global_rect().has_point(pos)
	close.modulate=Color("ffdc91") if over else Color.WHITE
	match event.event_type:
		XRToolsPointerEvent.Type.PRESSED:armed=over
		XRToolsPointerEvent.Type.EXITED:armed=false
		XRToolsPointerEvent.Type.RELEASED:
			if armed and over:dismiss.emit()
			armed=false
