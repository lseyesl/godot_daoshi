@tool
extends EditorPlugin
var panel
func _has_main_screen():return true
func _get_plugin_name():return "住户与物件"
func _get_plugin_icon():return EditorInterface.get_base_control().get_theme_icon("PackedScene","EditorIcons")
func _make_visible(value):
	if panel:panel.visible=value

func _enter_tree():
	panel=preload("panel.gd").new()
	panel.hide()
	panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
	EditorInterface.get_editor_main_screen().add_child(panel)
	panel.place.connect(insert)
	panel.open_source.connect(open)
	panel.play_lot.connect(launch)

func _exit_tree():
	if panel:panel.queue_free()

func open(path):
	if path.ends_with(".tscn"):EditorInterface.open_scene_from_path(path)
	elif path.ends_with(".gd"):EditorInterface.edit_script(load(path))
	elif path.ends_with(".tres"):EditorInterface.edit_resource(load(path))
	else:EditorInterface.get_file_system_dock().navigate_to_path(path)

func insert(path):
	var root=EditorInterface.get_edited_scene_root()
	var procedural=panel.db.Records.TYPES.has(path)
	if not root is Node3D or (not procedural and panel.db.depends(path,root.scene_file_path,{})):
		panel.note.text="请打开可接收该实例的独立 3D 场景，避免循环引用"
		return
	var scene=null if procedural else load(path)
	if not procedural and not scene is PackedScene:
		panel.note.text="无法读取场景，请刷新目录后重试"
		return
	var item=panel.db.visual(path) if procedural else scene.instantiate()
	if not item:
		panel.note.text="无法生成物件，请检查源文件"
		return
	var undo=get_undo_redo()
	undo.create_action("加入 "+item.name,UndoRedo.MERGE_DISABLE,root)
	undo.add_do_method(root,"add_child",item,true)
	undo.add_do_method(item,"set_owner",root)
	undo.add_do_reference(item)
	undo.add_undo_method(root,"remove_child",item)
	undo.commit_action()
	EditorInterface.get_selection().clear()
	EditorInterface.get_selection().add_node(item)
	panel.note.text="已放在当前场景原点，可撤销。保存场景后生效。"

func launch(id,night):
	if EditorInterface.is_playing_scene():
		panel.note.text="请先停止正在运行的游戏"
		return
	var cfg=ConfigFile.new()
	cfg.set_value("preview","lot",id)
	cfg.set_value("preview","night",night)
	if cfg.save("user://resident-preview.cfg")==OK:
		EditorInterface.play_custom_scene("res://addons/resident_catalog/visit.tscn")
	else:panel.note.text="无法写入试玩参数"
