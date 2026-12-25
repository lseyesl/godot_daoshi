@tool
extends EditorPlugin
const Report := preload("report.gd")
const ROOT := "user://art_validation"
var panel: VBoxContainer
var views: LineEdit
var phases: OptionButton
var profile: CheckBox
var status: Label
var baseline_button: Button
var review_button: Button
var open_button: Button
var pid := -1
var folder := ""
var pointer := ""
var saving := false
var started := 0

func _enter_tree() -> void:
	panel = VBoxContainer.new()
	panel.custom_minimum_size = Vector2(0,120)
	var controls := HBoxContainer.new()
	panel.add_child(controls)
	views = LineEdit.new()
	views.placeholder_text = "机位名称，以空格分隔"
	views.text = ProjectSettings.get_setting("art_validation/views","")
	views.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(views)
	phases = OptionButton.new()
	phases.add_item("白天 / 夜间")
	phases.add_item("昼 / 暮 / 夜 / 晨")
	controls.add_child(phases)
	profile = CheckBox.new()
	profile.text = "性能采样 · 30 帧"
	controls.add_child(profile)
	var actions := HBoxContainer.new()
	panel.add_child(actions)
	baseline_button = _button(actions,"保存新基准",_start.bind(true))
	review_button = _button(actions,"运行验收",_start.bind(false))
	open_button = _button(actions,"打开报告",_open)
	open_button.disabled = true
	_button(actions,"历史记录",_history)
	status = Label.new()
	status.text = "使用磁盘上已保存的工程。首次使用请先保存基准。"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(status)
	add_control_to_bottom_panel(panel,"技术美术验收")
	set_process(false)

func _button(parent: Control, title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _history() -> void:
	var path := ProjectSettings.globalize_path(ROOT)
	DirAccess.make_dir_recursive_absolute(path)
	OS.shell_open(path)

func _open() -> void:
	OS.shell_open(folder.path_join("index.html"))

func _busy(value: bool) -> void:
	baseline_button.disabled = value
	review_button.disabled = value
	views.editable = not value
	phases.disabled = value
	profile.disabled = value
	open_button.disabled = value or not FileAccess.file_exists(folder.path_join("index.html"))
	set_process(value)

func _start(save: bool) -> void:
	if pid>0:
		return
	var script: String = ProjectSettings.get_setting("art_validation/capture_script","res://addons/art_validation/capture.gd")
	var names := views.text.strip_edges().split(" ",false)
	var unique := {}
	for id in names:
		if not id.is_valid_identifier() or unique.has(id) or id in ["profile","debug"]:
			status.text = "机位名称无效或重复　"+id
			return
		unique[id] = true
	if names.is_empty() or not FileAccess.file_exists(script):
		status.text = "请设置有效机位与拍摄脚本。"
		return
	var phase := "four-times" if phases.selected==1 else "day-night"
	var key := (script+" "+views.text.strip_edges()+" "+phase+str(profile.button_pressed)).sha256_text()
	pointer = ROOT.path_join(key+".txt")
	var baseline := ""
	if not save:
		if FileAccess.file_exists(pointer):
			baseline = FileAccess.get_file_as_string(pointer)
		if baseline=="" or not FileAccess.file_exists(baseline.path_join("views.json")):
			status.text = "该机位、时段和采样组合还没有基准。"
			return
	saving = save
	started = Time.get_ticks_msec()
	var stamp := Time.get_datetime_string_from_system().replace(":","-")+"-"+str(started)
	folder = ProjectSettings.globalize_path(ROOT.path_join(stamp+("-base" if save else "-review")))
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		status.text = "无法创建输出目录"
		return
	var args := PackedStringArray(["--path",ProjectSettings.globalize_path("res://"),"--audio-driver","Dummy","--resolution","1280x800","--log-file",folder.path_join("capture.log"),"--script",script,"--",folder])
	args.append_array(names)
	args.append(phase)
	if profile.button_pressed:
		args.append("profile")
	args.append("review="+baseline)
	pid = OS.create_process(OS.get_executable_path(),args)
	if pid<=0:
		status.text = "拍摄进程启动失败"
		return
	_busy(true)

func _process(_delta: float) -> void:
	if pid<=0:
		return
	if OS.is_process_running(pid):
		status.text = "正在拍摄 · %d 秒　%s"%[(Time.get_ticks_msec()-started)/1000,folder]
		return
	var code := OS.get_process_exit_code(pid)
	pid = -1
	_busy(false)
	var result := Report.read(folder.path_join("result.json"))
	if result.is_empty() or open_button.disabled:
		status.text = "任务未完成，请检查 "+folder.path_join("capture.log")
	elif not result.get("ok",false):
		status.text = "需复核 · %d 项　%s"%[result.issues.size(),folder]
	elif code!=0:
		status.text = "拍摄进程异常退出，基准未更新。请检查 capture.log"
	elif saving and not Report.write(pointer,folder):
		status.text = "基准索引保存失败"
	else:
		status.text = ("基准已保存" if saving else "自动检查通过")+"　"+folder

func _exit_tree() -> void:
	set_process(false)
	if pid>0 and OS.is_process_running(pid):
		OS.kill(pid)
	remove_control_from_bottom_panel(panel)
	panel.free()
