extends Node
## Desktop front end. Keep standalone scenes and PCVR independent.
const Store=preload("chronicle.gd")
const WORLD="res://scenes/systems/campaign.tscn"
var slots=Store.new()
var automatic=Store.AUTO
var manual_slot=Store.MANUAL
var town
var overlay=CanvasLayer.new()
var panel=VBoxContainer.new()
var note:Label
var settings=ConfigFile.new()
var active=false
var back:Callable
var loading=false
var first
var dir_mode=false
var music
var clicks:AudioStreamPlayer
const OPTIONS="user://traveller.cfg"

func _ready():
	var args=OS.get_cmdline_user_args()
	if "--pcvr" in args or "--xr-sim" in args:
		load_town.call_deferred()
		return
	process_mode=Node.PROCESS_MODE_ALWAYS
	music=preload("town_score.gd").new()
	clicks=AudioStreamPlayer.new()
	add_child(music)
	add_child(clicks)
	clicks.volume_db=-19.
	get_tree().auto_accept_quit=false
	settings.load(OPTIONS)
	overlay.layer=80
	add_child(overlay)
	var bg=ColorRect.new()
	bg.color=Color("0b1619e9")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(bg)
	var center=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)
	var font=SystemFont.new()
	font.font_names=PackedStringArray(["Noto Serif CJK SC","SimSun","Songti SC"])
	font.fallbacks=[preload("res://assets/type/traveller.otf")]
	var theme=Theme.new()
	theme.default_font=font
	theme.default_font_size=21
	center.theme=theme
	center.add_child(panel)
	panel.add_theme_constant_override("separation",9)
	panel.custom_minimum_size.x=530
	apply()
	home()

func text_line(value:String,px:int,tint:String):
	var label=Label.new()
	label.text=value
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color",Color(tint))
	label.add_theme_font_size_override("font_size",px)
	panel.add_child(label)
	return label

func page(title:String,subtitle:String,exit:Callable):
	get_tree().paused=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	overlay.show()
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	first=null
	back=exit
	text_line("暮 鼓    /    沈 照 行 记",16,"bf7657")
	text_line(title,46,"f5e3bc")
	note=text_line(subtitle,18,"d0bc93")

func button(label:String,action:Callable,disabled:=false):
	var b=Button.new()
	b.text=label
	b.disabled=disabled
	b.custom_minimum_size.y=45
	var style=StyleBoxFlat.new()
	style.bg_color=Color("1c2a2b")
	b.add_theme_stylebox_override("normal",style)
	var highlight=style.duplicate()
	highlight.bg_color=Color("703827")
	highlight.border_width_left=4
	highlight.border_color=Color("e2b570")
	for key in ["hover","pressed","focus"]:b.add_theme_stylebox_override(key,highlight)
	b.pressed.connect(action)
	panel.add_child(b)
	if not disabled and not first:
		first=b
		b.grab_focus()
	return b

func exists(path):
	return FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak")

func home():
	music.start_track("title",-17.,true)
	page("归  灯  镇","归路有灯，来人无名。",Callable())
	button("继续行程",start.bind(automatic),not exists(automatic))
	button("新游戏",ask_new)
	button("读取手动存档",start.bind(manual_slot),not exists(manual_slot))
	button("设置",options)
	button("声音鉴赏",listen)
	button("导演模式",start.bind("director"))
	button("退出",quit_game)

func ask_new():
	if not exists(automatic):start("")
	else:confirm("将替换自动存档，手动存档保留。",start.bind(""))

func confirm(label,action):
	page("请 确 认",label,menu)
	button("取消",menu)
	button("确认",action)

func menu():
	if not active:
		home()
		return
	page("歇  脚","从山口续行，保留已提交的调查进度。",play)
	button("继续探索",play)
	button("手动保存",manual)
	button("读取手动存档",confirm.bind("将替换当前行程，未保存的变化会丢失。",start.bind(manual_slot)),not exists(manual_slot))
	button("回到山口",confirm.bind("保留进度，离开当前位置并清除临时效果。",recover))
	button("设置",options)
	button("返回主菜单",leave)
	button("退出游戏",quit_game)

func listen():
	music.silence()
	page("声 音 鉴 赏","含剧情线索与结局  ·  双击或按确认键播放",home)
	var list=ItemList.new()
	list.custom_minimum_size.y=275
	panel.add_child(list)
	for catalog in [music.Catalog.MUSIC,music.Catalog.SFX]:
		for id in catalog:
			var label="配乐    "+catalog[id] if catalog.has("title") else "音效    "+catalog[id][0]
			var i=list.add_item(label)
			list.set_item_tooltip(i,id)
			list.set_item_metadata(i,id)
	list.item_activated.connect(func(i):
		music.start_track(list.get_item_metadata(i),-12.)
		note.text="正在试听    "+list.get_item_text(i))
	button("停止试听",func():
		music.silence()
		note.text="试听已停止")
	button("返回",home)
	list.select(0)
	list.grab_focus()

func ui_sound(clip):
	clicks.stream=clip
	clicks.play()

func close_options():
	ui_sound(preload("res://assets/sfx/signal_ui_close.ogg"))
	menu()

func options(refresh:=false):
	if not refresh:ui_sound(preload("res://assets/sfx/signal_ui_open.ogg"))
	page("行 路 设 置","选择项目逐档调整，自动记住设置。",close_options)
	for row in [["volume","主音量",[100,75,50,25,0]],["look","转向灵敏度",[100,125,150,50,75]],["sub","对白字号",[23,27,31,20]],["brightness","亮度",[100,110,120,90]],["fps","帧率上限",[60,90,120,0,30]],["full","全屏",["关闭","开启"]]]:
		var value=settings.get_value("play",row[0],row[2][0])
		var title=row[1]+"    "+str(value)
		button(title,adjust.bind(row))
	button("返回",close_options)

func adjust(row):
	var values=row[2]
	var i=values.find(settings.get_value("play",row[0],values[0]))
	settings.set_value("play",row[0],values[(i+1)%values.size()])
	var focus=get_viewport().gui_get_focus_owner()
	var n=focus.get_index() if focus else 3
	apply()
	ui_sound(preload("res://assets/sfx/signal_ui_select.ogg"))
	options(true)
	panel.get_child(n).grab_focus()
	if settings.save(OPTIONS)!=OK:note.text="设置写入失败"

func apply():
	var volume=settings.get_value("play","volume",100)
	AudioServer.set_bus_mute(0,volume==0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.001,volume*.01)))
	Engine.max_fps=settings.get_value("play","fps",60)
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.get_value("play","full","关闭")=="开启" else DisplayServer.WINDOW_MODE_WINDOWED)
	if town and not dir_mode:
		town.echo_caption.add_theme_font_size_override("font_size",settings.get_value("play","sub",23))
		town.echo_caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		town.echo_caption.offset_top=-233
		town.town_environment.adjustment_enabled=true
		town.town_environment.adjustment_brightness=settings.get_value("play","brightness",100)*.01
		town.player.look_factor=settings.get_value("play","look",100)*.01

func manual():
	note.text="手动存档已保存" if slots.write(town,manual_slot)==OK else "未保存，请等演出结束或检查磁盘。"

func recover():
	if slots.write(town,automatic)==OK:start(automatic)
	else:note.text="暂时无法回山口，请先结束当前演出。"

func start(path:String):
	if loading:return
	loading=true
	music.silence()
	page("归  灯  镇","正在穿过山雾…",Callable())
	await get_tree().process_frame
	await get_tree().process_frame
	var filming=path=="director"
	var next=load("res://scenes/systems/director.tscn" if filming else WORLD).instantiate()
	next.process_mode=Node.PROCESS_MODE_PAUSABLE
	if not filming:next.set_meta("campaign",true)
	add_child(next)
	var archive=Store.new()
	if not filming and path!="" and not archive.resume(next,path):
		next.queue_free()
		loading=false
		menu()
		note.text="存档及备用副本不可用，原进度未更改。"
		return
	if town:
		remove_child(town)
		town.queue_free()
	town=next
	if filming:town.tree_exited.connect(studio_closed,CONNECT_ONE_SHOT)
	slots=archive
	dir_mode=filming
	loading=false
	active=true
	if not filming:
		apply()
		slots.dirty=true
	play()

func play():
	overlay.hide()
	get_tree().paused=false
	if not dir_mode:
		town.player.jump_block_until=Engine.get_physics_frames()+2
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func save_before_exit():
	if not active or dir_mode:return true
	if slots.write(town,automatic)==OK:return true
	confirm("当前无法保存，仍要放弃最近变化返回主菜单吗？",discard)
	return false

func discard():
	active=false
	dir_mode=false
	if town:
		remove_child(town)
		town.queue_free()
		town=null
	home()

func leave():
	if save_before_exit():discard()

func quit_game():
	if save_before_exit():get_tree().quit()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and not loading:quit_game()

func _process(delta):
	if active and not dir_mode and not get_tree().paused:slots.tick(town,delta,automatic)

func _input(event):
	if loading:
		get_viewport().set_input_as_handled()
		return
	var cancel=event.is_action_pressed("ui_cancel")
	if overlay.visible:
		if cancel and back.is_valid():back.call()
		else:return
	elif active and dir_mode:
		if not cancel:return
		discard()
	elif active and not get_tree().paused:
		if event.is_action_pressed("restart"):confirm("重新开始会替换自动存档，保留手动档。",start.bind(""))
		elif cancel:menu()
		else:return
	else:return
	get_viewport().set_input_as_handled()

func studio_closed():
	if not dir_mode or not is_inside_tree():return
	active=false
	dir_mode=false
	town=null
	home.call_deferred()

# Keep the launch window responsive while Godot reads the dependencies.
func load_town():
	const MAIN="res://scenes/main.tscn"
	loading=true
	var status=Label.new()
	status.add_theme_font_override("font",preload("res://assets/type/traveller.otf"))
	status.add_theme_font_size_override("font_size",24)
	status.add_theme_color_override("font_color",Color("e5d2aa"))
	add_child(overlay)
	overlay.add_child(panel)
	overlay.add_child(status)
	status.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	status.text="正在载入小镇…"
	await get_tree().process_frame
	# Keep script initializers on the main thread. Godot 4.7 retains
	# RefCounted objects when these scripts first load on a worker.
	var scripts=[]
	for path in ["res://scripts/town.gd","res://scripts/valley.gd","res://scripts/temple_hillside.gd","res://scripts/apparition.gd"]:
		var script=load(path)
		if not script:
			status.text="载入失败，请重新启动游戏"
			return
		scripts.append(script)
		await get_tree().process_frame
	var err=ResourceLoader.load_threaded_request(MAIN,"PackedScene",false)
	var progress=[]
	while err==OK:
		var state=ResourceLoader.load_threaded_get_status(MAIN,progress)
		if state==ResourceLoader.THREAD_LOAD_LOADED:
			status.text="正在布置街巷…"
			await get_tree().process_frame
			err=get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(MAIN))
			if err==OK:return
			break
		if state!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:break
		status.text="正在载入小镇… %d%%"%int(progress[0]*100.)
		await get_tree().process_frame
	status.text="载入失败，请重新启动游戏"
	push_error("Cannot load "+MAIN)
