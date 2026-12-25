extends Node
## The book and its pointer use a dedicated layer outside town collision masks.
signal dismiss
var armed:=false
var anchor: Camera3D
var dragging := false
var offset := Transform3D.IDENTITY
const REST = Transform3D(Basis.IDENTITY,Vector3(0,0,-1.65))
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
	screen.update_mode=screen.UpdateMode.UPDATE_THROTTLED
	screen.throttle_fps=30.
	var paper=StandardMaterial3D.new()
	paper.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	paper.no_depth_test=true
	paper.render_priority=105
	screen.material=paper
	anchor=rig.head
	anchor.add_child(screen)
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

func set_open(value:bool,writing:=false):
	dragging=false
	if value and not screen.top_level:
		var rest:=Transform3D(Basis.IDENTITY,Vector3(.11,-.055,-.60)) if writing else REST
		var placement := anchor.global_transform.orthonormalized()*rest
		screen.top_level=true
		screen.global_transform=placement
	elif not value:
		screen.top_level=false
		screen.transform=REST
	# Keep the writing plane within reach. Depth test so the brush stays visible.
	var size_m=Vector2(.88,.55) if writing else Vector2(1.984,1.24)
	if screen.screen_size!=size_m:
		screen.screen_size=size_m
		screen.material.no_depth_test=not writing
		screen.set_material(screen.material) # XR Tools duplicates the material for its viewport texture.
		screen.update_mode=screen.UpdateMode.UPDATE_ALWAYS if writing else screen.UpdateMode.UPDATE_THROTTLED
	armed=false
	close.visible=value and not writing
	pointer.visible=close.visible
	pointer.enabled=close.visible
	screen.enabled=value

# A grip edge anywhere starts a six-axis drag. Losing tracking releases it.
func drag(hand:Node3D, held:bool, pressed:bool):
	if not held or not screen.top_level:
		dragging=false
		return
	if pressed:
		offset=hand.global_transform.affine_inverse()*screen.global_transform
		dragging=true
		armed=false
	if dragging:
		screen.global_transform=hand.global_transform*offset

func on_pointer(event:XRToolsPointerEvent):
	if dragging:return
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
