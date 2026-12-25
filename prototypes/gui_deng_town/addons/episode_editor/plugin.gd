@tool
extends EditorPlugin
var panel
func _has_main_screen():return true
func _get_plugin_name():return "单元故事"
func _get_plugin_icon():return EditorInterface.get_base_control().get_theme_icon("Script","EditorIcons")
func _make_visible(value):
	if panel:panel.visible=value
func _enter_tree():
	panel=preload("panel.gd").new()
	panel.hide()
	panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
	EditorInterface.get_editor_main_screen().add_child(panel)
	panel.play.connect(play)
	panel.catalog.connect(func():EditorInterface.set_main_screen_editor("住户与物件"))
func _exit_tree():
	if panel:panel.queue_free()

func play(item):
	if EditorInterface.is_playing_scene():
		panel.note.text="请先停止正在运行的游戏"
		return
	var cfg=ConfigFile.new()
	cfg.set_value("demo","story",item)
	if cfg.save("user://episode-demo.cfg")!=OK:
		panel.note.text="试玩参数写入失败"
		return
	EditorInterface.play_custom_scene("res://addons/episode_editor/demo.tscn")
