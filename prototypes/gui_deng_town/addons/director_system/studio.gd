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
	var font=SystemFont.new()
	font.font_names=["Noto Serif CJK SC","Microsoft YaHei","PingFang SC"]
	tools.theme=Theme.new()
	tools.theme.default_font=font
	var title=Label.new()
	title.text="拍摄   /   DIRECTOR     ·     01"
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
	performance.restore(actors)
	cue_time.set_value_no_signal(0.)
	recording=false
	reviewing=false
	rig=null
	mixer=null
	playing=false
	cursor=0.
	time_field.set_value_no_signal(0.)
	ruler.set_value_no_signal(0.)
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
	gestures.clear()
	audio_picker.clear()
	for label in gesture_bank:gestures.add_item(label)
	for id in performance.bank:audio_picker.add_item(id)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	status.text="独立拍摄   ·   F9 面板   ·   种子 %d"%session_seed

func exit_session():
	if get_tree().current_scene==self:get_tree().quit()
	else:queue_free()

func _exit_tree():
	Input.mouse_mode=previous_mouse

func build_tools():
	camera_tools()
	climate_tools()
	cast_tools()
	timeline_tools()
	record_tools()
	output_tools()
	performance_tools()
func prepare_stage():pass
func stage_ready():
	bind_camera()
	overrides.clear()
	directions.clear()
	actors.clear()
	cast_picker.clear()

var lens=Camera3D.new()
var subject:Node3D
var view:Camera3D
var figure:Node3D
var mode:=2
var mode_picker=OptionButton.new()
var fov:=62.
var hud:=true
var hud_layers=[]
var eye_height:=1.58

func line(parent):
	var box=HBoxContainer.new()
	parent.add_child(box)
	return box

func number(parent,title,low,high,step,value,change):
	var row=line(parent)
	var label=Label.new()
	label.text=title
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var spin=SpinBox.new()
	spin.min_value=low
	spin.max_value=high
	spin.step=step
	spin.value=value
	spin.custom_minimum_size.x=152
	spin.value_changed.connect(change)
	row.add_child(spin)
	return spin

func camera_tools():
	add_child(lens)
	lens.near=.035
	var box=tab("镜头")
	for label in ["自由运镜","第一人称","第三人称","固定机位"]:mode_picker.add_item(label)
	box.add_child(mode_picker)
	mode_picker.item_selected.connect(camera_mode)
	zoom=number(box,"视角 FOV",20,110,1,fov,func(x):fov=x)
	button(box,"切换游戏界面   H",func():show_hud(not hud))
	var help=Label.new()
	help.text="F9 收起面板    1–4 切换机位\n自由镜头   右键拖动   WASD   Q/E 升降"
	box.add_child(help)

func bind_camera():
	hud_layers=stage.find_children("*","CanvasLayer",true,false).filter(func(layer):return layer.visible)
	view=null
	var cameras=stage.find_children("*","Camera3D",true,false)
	if not cameras.is_empty():view=cameras[0]
	subject=stage as Node3D
	figure=null
	if view:lens.global_transform=view.global_transform
	lens.make_current()
	camera_mode(2)
	show_hud(true)

func show_hud(value):
	hud=value
	for layer in hud_layers:
		if is_instance_valid(layer):layer.visible=value

func camera_mode(index):
	mode=index
	mode_picker.select(index)
	if figure:figure.visible=mode!=1
	if subject is CharacterBody3D:
		subject.set_physics_process(mode!=0 and not reviewing and not pinned(subject))
		subject.set_process_unhandled_input(mode!=0 and not reviewing and not controls.visible)
	if stage:stage.set_process_unhandled_input(mode!=0 and not reviewing and not controls.visible)
	update_lens()

func update_lens():
	if not stage:return
	if mode==2 and view:lens.global_transform=view.global_transform
	if mode==1 and subject:
		var orientation=view.global_basis if view else subject.global_basis
		lens.global_transform=Transform3D(orientation,subject.global_position+Vector3.UP*eye_height)
	lens.fov=fov

func _input(event):
	if exporting:return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_F9:
			controls.visible=not controls.visible
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if controls.visible or mode==0 else Input.MOUSE_MODE_CAPTURED
			camera_mode(mode)
		elif get_viewport().gui_get_focus_owner() is LineEdit:return
		elif event.keycode>=KEY_1 and event.keycode<=KEY_4:camera_mode(event.keycode-KEY_1)
		elif event.keycode==KEY_R:toggle_record()
		elif event.keycode==KEY_H:show_hud(not hud)
		else:return
		get_viewport().set_input_as_handled()
	if mode==0 and event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		lens.rotation.y-=event.relative.x*.003
		lens.rotation.x=clampf(lens.rotation.x-event.relative.y*.003,-1.54,1.54)
		get_viewport().set_input_as_handled()

func _process(dt):
	if exporting:return
	if playing:
		performance.fire(cursor,cursor+dt)
		seek(minf(cursor+dt,duration()))
		if cursor>=duration():playing=false
		return
	if not stage:return
	if mode==0 and not get_viewport().gui_get_focus_owner() is LineEdit:
		var axis=Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_E))-float(Input.is_key_pressed(KEY_Q)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
		lens.position+=lens.basis*axis.normalized()*dt*(8. if Input.is_key_pressed(KEY_SHIFT) else 2.6)
	update_lens()

var overrides={}
var fields={}
const RANGES={"hour":[0.,23.99,.05,17.],"rain":[0.,1.,.05,0.],"fog":[0.,.12,.001,.02],"light":[0.,3.,.05,1.],"sound":[-60.,6.,1.,0.]}

func climate_tools():
	var box=tab("环境")
	var labels=["时刻","雨量","雾密度","主光倍率","环境音 dB"]
	for key in RANGES:
		var r=RANGES[key]
		fields[key]=number(box,labels.pop_front(),r[0],r[1],r[2],r[3],func(v):set_control(key,v))
	button(box,"应用全部参数",func():
		for key in fields:set_control(key,fields[key].value))
	button(box,"取消覆盖并重置",reset_stage)
	button(box,"闪电",func():event("flash"))

func set_control(key:String,value:float):
	if not RANGES.has(key) or not is_finite(value):return
	var r=RANGES[key]
	overrides[key]=clampf(value,r[0],r[1])
	fields[key].set_value_no_signal(overrides[key])
	if stage:apply_control(key,overrides[key])

func apply_control(key,value):
	if stage.has_method("director_control"):stage.director_control(key,value)

func event(key):
	if stage.has_method("director_event"):stage.director_event(key)

var actors={}
var directions={}
var cast_picker=OptionButton.new()
var action_picker=OptionButton.new()
var marks=[]
var shown=CheckBox.new()
var action_ids=["hold","idle","walk","run","jump","scatter","watch","freeze","guide","rest"]

func cast_tools():
	var box=tab("演员")
	box.add_child(cast_picker)
	cast_picker.item_selected.connect(read_mark)
	for axis in ["X","Y","Z","朝向 °"]:
		marks.append(number(box,axis,-5000.,5000.,.05,0.,func(_x):pass))
	shown.text="入镜"
	box.add_child(shown)
	for label in ["定点","待机","行走","跑步","跳跃","惊散","注视","静止","引路","休息"]:action_picker.add_item(label)
	box.add_child(action_picker)
	var row=line(box)
	button(row,"调度",func():
		if cast_picker.selected>=0:
			direct(cast_picker.get_item_text(cast_picker.selected),Vector3(marks[0].value,marks[1].value,marks[2].value),marks[3].value,shown.button_pressed,action_ids[action_picker.selected]))
	button(row,"读取站位",func():read_mark(cast_picker.selected))
	button(row,"解除",func():
		if cast_picker.selected>=0:release_actor(cast_picker.get_item_text(cast_picker.selected)))

func register_actor(id,node):
	actors[id]=node
	cast_picker.add_item(id)
	if actors.size()==1:read_mark(0)

func read_mark(index):
	if index<0:return
	var actor=actors[cast_picker.get_item_text(index)]
	for i in 3:marks[i].value=actor.global_position[i]
	marks[3].value=actor.global_rotation_degrees.y
	shown.button_pressed=actor.visible
	action_picker.select(0)

func direct(id,point,yaw,visible_now,action):
	if not actors.has(id):return
	if actors[id]==subject and reviewing:resume_live()
	var actor=actors[id]
	if not directions.has(id):
		directions[id]={"original":actor.global_transform,"visible":actor.visible}
	var cue=directions[id]
	cue.point=point
	cue.yaw=yaw
	cue.shown=visible_now
	cue.action=action
	apply_mark(id)
	perform(actor,action)

func apply_mark(id):
	var cue=directions[id]
	var actor=actors[id]
	actor.global_position=cue.point
	actor.global_rotation_degrees.y=cue.yaw
	actor.visible=cue.shown

func perform(actor,action):
	if actor.has_method("director_action"):actor.director_action(action)

func release_actor(id):
	if not directions.has(id):return
	var actor=actors[id]
	actor.global_transform=directions[id].original
	actor.visible=directions[id].visible
	directions.erase(id)
	perform(actor,"release")

func _physics_process(_dt):
	if exporting:return
	if recording:capture_pose(_dt)
	for id in directions:
		if not reviewing or actors[id]!=subject:apply_mark(id)
	if performance.original:performance.apply_visibility(actors,cursor)

var keys:Array=[]
var cursor:=0.
var playing:=false
var time_field
var ruler=HSlider.new()
var path_enabled=CheckBox.new()
var edit
var zoom

func timeline_tools():
	edit=tab("剪辑")
	time_field=number(edit,"秒",0.,3600.,.01,0.,scrub)
	ruler.step=.01
	ruler.max_value=1.
	ruler.value_changed.connect(scrub)
	edit.add_child(ruler)
	path_enabled.text="按关键帧运镜"
	path_enabled.toggled.connect(func(_v):refresh_keys())
	path_enabled.button_pressed=true
	edit.add_child(path_enabled)
	var row=line(edit)
	button(row,"插入/更新",func():add_key(cursor,lens.global_transform,fov))
	button(row,"删除",func():
		for i in keys.size():
			if absf(keys[i].t-cursor)<.005:
				keys.remove_at(i)
				break
		refresh_keys())
	button(row,"清空镜头",func():keys.clear();refresh_keys())
	row=line(edit)
	button(row,"回到起点",func():scrub(0.))
	button(row,"播放 / 暂停",toggle_play)

func add_key(t,pose,angle):
	keys=keys.filter(func(k):return absf(k.t-t)>=.005)
	keys.append({"t":t,"pose":pose.orthonormalized(),"angle":angle})
	keys.sort_custom(func(a,b):return a.t<b.t)
	refresh_keys()

func refresh_keys():
	refresh_cues()
	ruler.max_value=maxf(1.,duration())
	ruler.set_value_no_signal(cursor)
	status.text="镜头 %d 帧   ·   %.2f 秒"%[keys.size(),duration()]

func duration():
	return maxf(performance.length(),maxf(keys.back().t if keys and path_enabled.button_pressed else 0.,take.back().t if take else 0.))

func interval(track,t):
	var lo=0
	var hi=track.size()-1
	while hi-lo>1:
		var mid=(hi+lo)>>1
		if track[mid].t<=t:lo=mid
		else:hi=mid
	var a=track[lo]
	var b=track[hi]
	return [a,b,clampf((t-a.t)/maxf(.000001,b.t-a.t),0.,1.)]

func scrub(t):
	performance.silence()
	playing=false
	seek(t)

func seek(t):
	if recording:toggle_record()
	if take:
		replay(t)
		performance.pose(rig,t)
	performance.apply_visibility(actors,t)
	cue_time.set_value_no_signal(t)
	cursor=t
	time_field.set_value_no_signal(t)
	ruler.set_value_no_signal(t)
	if path_enabled.button_pressed and keys:
		if mode!=3:camera_mode(3)
		var pair=interval(keys,t)
		var u=smoothstep(0.,1.,pair[2])
		lens.global_transform=pair[0].pose.interpolate_with(pair[1].pose,u)
		fov=lerpf(pair[0].angle,pair[1].angle,u)
		zoom.set_value_no_signal(fov)
	update_lens()

func toggle_play():
	if cursor>=duration():seek(0.)
	playing=not playing and duration()>0.
	if not playing:performance.silence()

var take:Array=[]
var recording:=false
var reviewing:=false
var stage_physics:=false
var rig:Skeleton3D
var mixer:AnimationPlayer
var elapsed:=0.

func record_tools():
	var row=line(edit)
	button(row,"录制 / 停止 R",toggle_record)
	button(row,"恢复操控",resume_live)
	button(row,"清除动作",func():resume_live();take.clear();refresh_keys())

func toggle_record():
	if recording:
		recording=false
		refresh_keys()
		return
	if not subject:return
	resume_live()
	for id in directions.keys():
		if actors[id]==subject:release_actor(id)
	if mode==0:camera_mode(2)
	take.clear()
	elapsed=0.
	recording=true
	status.text="录制中   ·   R 停止"

func capture_pose(dt):
	var bones:Array=[]
	if rig:
		for i in rig.get_bone_count():bones.append(rig.get_bone_pose(i))
	take.append({"t":elapsed,"root":subject.global_transform,"body":figure.transform if figure else Transform3D.IDENTITY,"view":view.global_transform if view else lens.global_transform,"bones":bones})
	elapsed+=dt
	if elapsed>=300.:toggle_record()

func replay(t):
	if not reviewing:
		reviewing=true
		stage_physics=stage.is_physics_processing()
		stage.set_physics_process(false)
		if mixer:mixer.pause()
		camera_mode(mode)
	var pair=interval(take,t)
	var a=pair[0]
	var b=pair[1]
	var u=pair[2]
	subject.global_transform=a.root.interpolate_with(b.root,u)
	if figure:figure.transform=a.body.interpolate_with(b.body,u)
	if view:view.global_transform=a.view.interpolate_with(b.view,u)
	if rig and a.bones.size()==rig.get_bone_count() and b.bones.size()==a.bones.size():
		for i in a.bones.size():rig.set_bone_pose(i,a.bones[i].interpolate_with(b.bones[i],u))

func resume_live():
	performance.restore(actors)
	playing=false
	recording=false
	if reviewing:stage.set_physics_process(stage_physics)
	if reviewing and mixer and mixer.assigned_animation!=&"":mixer.play()
	reviewing=false
	camera_mode(mode)

func pinned(actor):
	for id in directions:
		if actor==actors[id]:return true
	return false

var exporting:=false
var slot
var fps_picker
var last_dir:String
const STORAGE="user://director/"

func output_tools():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STORAGE))
	slot=number(edit,"方案编号",1,999,1,1,func(_x):pass)
	var row=line(edit)
	button(row,"保存方案",func():save_plan())
	button(row,"打开方案",func():load_plan())
	fps_picker=number(edit,"输出帧率",12,60,1,24,func(_x):pass)
	button(edit,"无界面导出 PNG + MP4",func():await export_take(int(fps_picker.value)))
	button(edit,"打开输出目录",func():OS.shell_open(ProjectSettings.globalize_path(STORAGE)))

func scene_id():return 0
func restore_scene(_id):reset_stage()

func plan_path():return STORAGE+"slot-%03d.take"%int(slot.value)

func vacant_slot():
	for i in range(1,1000):
		slot.value=i
		if not FileAccess.file_exists(plan_path()):return true
	return false
func save_plan():
	if recording:toggle_record()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STORAGE))
	var file=FileAccess.open(plan_path(),FileAccess.WRITE)
	if not file:
		status.text="保存失败"
		return false
	file.store_var({"version":1,"performance":performance.snapshot(),"scene":scene_id(),"seed":session_seed,"overrides":overrides,"marks":directions,"keys":keys,"take":take,"mode":mode,"lens":lens.global_transform,"fov":fov,"path":path_enabled.button_pressed,"fps":fps_picker.value},false)
	file.close()
	status.text="已保存 "+plan_path()
	return true

func load_plan():
	var file=FileAccess.open(plan_path(),FileAccess.READ)
	if not file:
		status.text="找不到方案"
		return false
	var data=file.get_var(false)
	file.close()
	if not data is Dictionary or data.get("version")!=1 or not data.has_all(["scene","seed","overrides","marks","keys","take","mode","lens","fov","path","fps"]):
		status.text="方案损坏或版本不符"
		return false
	session_seed=data.seed
	restore_scene(data.scene)
	for key in data.overrides:set_control(key,data.overrides[key])
	for id in data.marks:
		var cue=data.marks[id]
		direct(id,cue.point,cue.yaw,cue.shown,cue.action)
	performance.load_tracks(data.get("performance",{}))
	keys=data.keys
	take=data.take
	path_enabled.button_pressed=data.path
	fps_picker.value=data.fps
	lens.global_transform=data.lens
	fov=data.fov
	zoom.set_value_no_signal(fov)
	camera_mode(data.mode)
	refresh_keys()
	scrub(0.)
	return true

func export_take(fps:int):
	if exporting or duration()<=0. or DisplayServer.get_name()=="headless":
		status.text="需要有画面的窗口和非零时长"
		return false
	fps=clampi(fps,12,60)
	last_dir=ProjectSettings.globalize_path(STORAGE+"shot-%d-%d"%[int(Time.get_unix_time_from_system()),Time.get_ticks_msec()])
	if DirAccess.make_dir_recursive_absolute(last_dir)!=OK:
		status.text="无法创建输出目录"
		return false
	var saved=[controls.visible,hud,stage.process_mode,cursor,reviewing,mode,lens.global_transform,fov]
	exporting=true
	playing=false
	controls.hide()
	show_hud(false)
	if recording:toggle_record()
	stage.process_mode=Node.PROCESS_MODE_DISABLED
	var ok=true
	var count=ceili(duration()*fps-.00001)
	for i in count:
		seek(float(i)/fps)
		await RenderingServer.frame_post_draw
		var frame=get_viewport().get_texture().get_image()
		if not frame or frame.save_png(last_dir+"/%05d.png"%i)!=OK:
			ok=false
			break
	stage.process_mode=saved[2]
	seek(saved[3])
	if not saved[4]:resume_live()
	lens.global_transform=saved[6]
	fov=saved[7]
	zoom.set_value_no_signal(fov)
	controls.visible=saved[0]
	show_hud(saved[1])
	camera_mode(saved[5])
	exporting=false
	if not ok:
		status.text="写入失败，请检查磁盘空间"
		return false
	var log=[]
	var result=OS.execute("ffmpeg",["-loglevel","error","-framerate",str(fps),"-i",last_dir+"/%05d.png"]+performance.audio_args(float(count)/fps)+["-vf","pad=ceil(iw/2)*2:ceil(ih/2)*2","-c:v","libx264","-pix_fmt","yuv420p","-crf","16","-movflags","+faststart",last_dir+"/shot.mp4"],log,true)
	status.text=("PNG 和 MP4 已输出" if result==0 else "已保留 PNG，请检查 FFmpeg")+"   ·   "+last_dir.get_file()
	print(status.text,log)
	return result==0

var performance=preload("performance.gd").new()
var gesture_bank={"原姿态":{}}
var gestures=OptionButton.new()
var audio_picker=OptionButton.new()
var cue_time
var cue_list=ItemList.new()

func performance_tools():
	add_child(performance)
	var box=tab("表演")
	cue_time=number(box,"秒",0.,3600.,.01,0.,scrub)
	box.add_child(gestures)
	button(box,"插入姿态",func():
		if take.is_empty():
			status.text="请先录制动作"
			return
		performance.key(cursor,gesture_bank[gestures.get_item_text(gestures.selected)])
		refresh_keys()
		scrub(cursor))
	var row=line(box)
	for label in ["演员入镜","演员退场"]:
		button(row,label,func():
			if cast_picker.selected<0:return
			performance.show_at(cursor,cast_picker.get_item_text(cast_picker.selected),label=="演员入镜")
			refresh_keys()
			scrub(cursor))
	box.add_child(audio_picker)
	var volume=number(box,"音量 dB",-60,6,1,-9,func(_x):pass)
	var pan=number(box,"导出声像",-1,1,.05,0,func(_x):pass)
	button(box,"插入声音",func():
		if audio_picker.selected>=0:
			performance.sound(cursor,audio_picker.get_item_text(audio_picker.selected),volume.value,pan.value)
			refresh_keys())
	cue_list.custom_minimum_size.y=110
	box.add_child(cue_list)
	cue_list.item_activated.connect(func(i):scrub(cue_list.get_item_metadata(i)[1].t))
	row=line(box)
	button(row,"删除选中",func():
		if not cue_list.is_anything_selected():return
		var ref=cue_list.get_item_metadata(cue_list.get_selected_items()[0])
		performance.restore(actors)
		ref[0].erase(ref[1])
		refresh_keys()
		scrub(cursor))
	button(row,"播放 / 暂停",toggle_play)

func refresh_cues():
	cue_list.clear()
	for track in [performance.poses,performance.visibility,performance.sounds]:
		for k in track:
			var name_text=k.get("id","姿态")
			if k.has("shown"):name_text+=(" 入镜" if k.shown else " 退场")
			var i=cue_list.add_item("%.3f s   %s"%[k.t,name_text])
			cue_list.set_item_metadata(i,[track,k])
