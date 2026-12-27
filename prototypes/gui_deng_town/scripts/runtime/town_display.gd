extends RefCounted
## Keep labels owned by the town for episode overrides and the XR mirror.
const Interaction=preload("res://addons/story_runtime/interaction.gd")
var last_minute := -1
var last_phase := ""

func install(host) -> void:
	Interaction.bind("field_guide",KEY_F1,JOY_BUTTON_START)
	var hud:=CanvasLayer.new()
	host.add_child(hud)
	var font:=SystemFont.new()
	font.font_names=PackedStringArray(["Noto Sans CJK SC","Microsoft YaHei","PingFang SC","Heiti SC"])
	font.fallbacks=[preload("res://assets/type/traveller.otf")]
	for label: Label in [host.journal,host.controls,host.prompt,host.clock_label,host.echo_caption]:
		label.add_theme_font_override("font",font)
		label.add_theme_color_override("font_color",Color("#ece2cc"))
		label.add_theme_color_override("font_outline_color",Color("#171c20"))
		label.add_theme_constant_override("outline_size",7)
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		hud.add_child(label)
	host.clock_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	host.clock_label.offset_left = -232
	host.clock_label.offset_right = -24
	host.clock_label.offset_top = 18
	host.clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	host.clock_label.add_theme_font_size_override("font_size", 21)
	host.echo_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	host.echo_caption.offset_top=-205
	host.echo_caption.offset_bottom=-142
	host.echo_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	host.echo_caption.add_theme_font_size_override("font_size",23)
	host.journal.position=Vector2(24,18)
	host.journal.add_theme_font_size_override("font_size",24)
	host.controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	host.controls.offset_left=24
	host.controls.offset_top=-36
	host.refresh_controls()
	host.controls.add_theme_font_size_override("font_size",16)
	host.prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	host.prompt.offset_top=-125
	host.prompt.offset_bottom=-76
	host.prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	host.prompt.add_theme_font_size_override("font_size",23)
	host.field_guide=preload("res://scripts/interaction_hud.gd").new()
	hud.add_child(host.field_guide)
	host.field_guide.setup(host)

func update_clock(label:Label, clock, notice:bool):
	var minutes := floori(clock.hour * 60.0)
	var night:bool = clock.is_night()
	var phase := "黑夜" if night else "白天"
	if notice:
		phase = "暮鼓 · 入夜" if night else "晨钟 · 天明"
	if minutes == last_minute and phase == last_phase:return
	last_minute = minutes
	last_phase = phase
	label.text = "%02d:%02d  %s" % [floori(clock.hour), minutes % 60, phase]
