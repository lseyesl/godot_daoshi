@tool
extends PanelContainer
signal play(item:Dictionary)
signal catalog
const Book=preload("res://story/episodes.gd")
const DB="res://story/episodes.tres"
const HOMES="res://scenes/interiors/residents.tres"
var file:=DB
var homes
var revision:String
var items:Array=[]
var selected:=-1
var cursor:=0
var dirty:=false
var busy:=false
var stories=ItemList.new()
var steps=ItemList.new()
var uid=LineEdit.new()
var title=LineEdit.new()
var enabled=CheckBox.new()
var ending=LineEdit.new()
var lots=OptionButton.new()
var phase=OptionButton.new()
var effect=OptionButton.new()
var ghost=OptionButton.new()
var clue=LineEdit.new()
var sample=Label.new()
var details=VBoxContainer.new()
var route=VBoxContainer.new()
var note=Label.new()
var confirm=ConfirmationDialog.new()
var preview_button:Button

func add(parent,node,grow=false):
	parent.add_child(node)
	if grow:
		if parent is HBoxContainer:node.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		else:node.size_flags_vertical=Control.SIZE_EXPAND_FILL
	return node

func label(parent,value):
	var node=add(parent,Label.new())
	node.text=value
	node.modulate=Color("e2bc80")
	return node

func button(parent,text,action):
	var b=add(parent,Button.new())
	b.text=text
	b.pressed.connect(action)
	return b

func _ready():
	var bg=StyleBoxFlat.new()
	bg.bg_color=Color("17252a")
	bg.set_content_margin_all(14)
	add_theme_stylebox_override("panel",bg)
	theme=Theme.new()
	var font=SystemFont.new()
	font.font_names=PackedStringArray(["Noto Sans CJK SC","Microsoft YaHei","PingFang SC"])
	theme.default_font=font
	theme.default_font_size=15
	var base=add(self,VBoxContainer.new())
	var head=add(base,HBoxContainer.new())
	label(head,"归灯镇   /   单元故事").add_theme_font_size_override("font_size",21)
	add(head,Control.new(),true)
	button(head,"住户与物件",func():catalog.emit())
	button(head,"重新载入",func():ask("放弃全部草稿并重新读取？",reload_data) if dirty else reload_data())
	preview_button=button(head,"试玩本篇",preview)
	button(head,"保存全部",save_all)
	add(base,HSeparator.new())
	var body=add(base,HBoxContainer.new(),true)
	body.add_theme_constant_override("separation",15)
	var side=add(body,VBoxContainer.new())
	side.custom_minimum_size.x=185
	label(side,"篇目   /   ● 已启用")
	add(side,stories,true)
	stories.item_selected.connect(func(i):select(i))
	var tools=add(side,HBoxContainer.new())
	button(tools,"新建",create)
	button(tools,"复制",duplicate_story)
	button(tools,"删除",remove_story)
	add(body,route,true)
	route.custom_minimum_size.x=245
	label(route,"标题")
	add(route,title)
	title.max_length=20
	label(route,"剧情 ID")
	add(route,uid)
	uid.max_length=48
	enabled.text="在原镇启用"
	add(route,enabled)
	enabled.toggled.connect(func(_v):update_data())
	label(route,"按顺序调查")
	add(route,steps,true)
	steps.item_selected.connect(show_step)
	var bar=add(route,HBoxContainer.new())
	for pair in [["新增",insert_step],["上移",move.bind(-1)],["下移",move.bind(1)],["移除",remove_step]]:
		button(bar,pair[0],pair[1])
	label(route,"结局   /   最后一条线索后显示")
	add(route,ending)
	ending.max_length=40
	var scroll=add(body,ScrollContainer.new(),true)
	scroll.custom_minimum_size.x=292
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	add(scroll,details)
	details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation",8)
	for pair in [["住宅与物件",lots],["触发时辰",phase],["夜间显灵",ghost],["室内环境",effect],["线索文字",clue]]:
		label(details,pair[0])
		add(details,pair[1])
		if pair[1] is OptionButton:
			pair[1].fit_to_longest_item=false
			pair[1].item_selected.connect(func(_i):update_data())
		if pair[1]==lots:button(details,"同步已保存的住宅物件",sync_asset)
	for name in Book.PHASES:phase.add_item(name)
	for name in Book.EFFECTS:effect.add_item(name)
	for name in Book.GHOSTS.values():ghost.add_item(name)
	clue.max_length=40
	for field in [uid,title,ending,clue]:field.text_changed.connect(func(_v):update_data())
	add(details,HSeparator.new())
	add(details,sample)
	sample.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	sample.modulate=Color("a0c7c9")
	add(base,HSeparator.new())
	add(base,note)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_child(confirm)
	reload_data()

func ask(text,action):
	confirm.dialog_text=text
	for connection in confirm.confirmed.get_connections():confirm.confirmed.disconnect(connection.callable)
	confirm.confirmed.connect(action,CONNECT_ONE_SHOT)
	confirm.popup_centered()

func reload_data():
	var db=ResourceLoader.load(file,"",ResourceLoader.CACHE_MODE_IGNORE)
	if not db is Book:
		note.text="读取失败，保留草稿"
		return
	homes=ResourceLoader.load(HOMES,"",ResourceLoader.CACHE_MODE_IGNORE)
	lots.clear()
	for id in Book.Homes.LOTS:lots.add_item("%02d  ·  %s"%[id,homes.row(id)[1]],id)
	revision=FileAccess.get_sha256(file)
	items=db.stories.duplicate(true)
	dirty=false
	select(0)

func select(index):
	selected=mini(index,items.size()-1)
	busy=true
	stories.clear()
	for item in items:stories.add_item(("●  " if item.enabled else "○  ")+item.title)
	route.visible=selected>=0
	details.visible=route.visible
	preview_button.disabled=selected<0
	if selected>=0:
		stories.select(selected)
		var item=items[selected]
		title.text=item.title
		uid.text=item.id
		enabled.button_pressed=item.enabled
		ending.text=item.ending
		steps.clear()
		for s in item.steps:steps.add_item("")
		show_step(0)
	busy=false
	refresh()

func show_step(i):
	cursor=i
	var s=items[selected].steps[i]
	steps.select(i)
	lots.select(lots.get_item_index(s.lot))
	phase.select(s.phase)
	ghost.select(Book.GHOSTS.keys().find(s.ghost))
	effect.select(s.effect)
	clue.text=s.text
	refresh()

func refresh():
	var problem=Book.validate(items,homes)
	note.text=("有未保存的修改    " if dirty else "已载入    ")+(problem if problem else "共 %d 篇    ·    试玩仅使用当前篇，关闭编辑器前请保存"%items.size())
	if selected<0:return
	var item=items[selected]
	stories.set_item_text(selected,("●  " if item.enabled else "○  ")+item.title)
	for i in item.steps.size():
		var s=item.steps[i]
		steps.set_item_text(i,"%02d    %02d 号 · %s    %s"%[i+1,s.lot,homes.row(s.lot)[1],Book.PHASES[s.phase]])
	var row=homes.row(item.steps[cursor].lot)
	sample.text="%s\n白天  %s\n夜间  %s\n\n%s"%[item.steps[cursor].asset,row[2],row[3],clue.text]

func sync_asset():
	homes=ResourceLoader.load(HOMES,"",ResourceLoader.CACHE_MODE_IGNORE)
	for i in lots.item_count:
		var id=lots.get_item_id(i)
		lots.set_item_text(i,"%02d  ·  %s"%[id,homes.row(id)[1]])
	var step=items[selected].steps[cursor]
	step.asset=Book.Homes.asset_id(homes.row(step.lot)[0])
	dirty=true
	refresh()

func update_data():
	if busy or selected<0:return
	var item=items[selected]
	item.id=uid.text.strip_edges()
	item.title=title.text.strip_edges()
	item.enabled=enabled.button_pressed
	item.ending=ending.text.strip_edges()
	var s=item.steps[cursor]
	if s.lot!=lots.get_selected_id():
		s.lot=lots.get_selected_id()
		s.asset=Book.Homes.asset_id(homes.row(s.lot)[0])
	s.phase=phase.selected
	s.ghost=Book.GHOSTS.keys()[ghost.selected]
	s.effect=effect.selected
	s.text=clue.text.strip_edges()
	dirty=true
	refresh()

func create():
	items.append({"id":"","title":"新篇","enabled":false,"ending":"","steps":[Book.step(9,homes)]})
	dirty=true
	select(items.size()-1)

func duplicate_story():
	if selected<0:return
	var copy=items[selected].duplicate(true)
	copy.id=""
	copy.enabled=false
	items.append(copy)
	dirty=true
	select(items.size()-1)

func remove_story():
	if selected>=0:ask("删除《%s》？保存全部后生效。"%items[selected].title,erase_current)

func erase_current():
	items.remove_at(selected)
	dirty=true
	select(0)

func insert_step():
	var list=items[selected].steps
	list.insert(cursor+1,Book.step(lots.get_selected_id(),homes))
	dirty=true
	steps.add_item("")
	show_step(cursor+1)

func move(direction):
	var target=cursor+direction
	var list=items[selected].steps
	if target<0 or target>=list.size():return
	var row=list.pop_at(cursor)
	list.insert(target,row)
	dirty=true
	show_step(target)

func remove_step():
	var list=items[selected].steps
	if list.size()==1:return
	list.remove_at(cursor)
	steps.remove_item(cursor)
	dirty=true
	show_step(maxi(0,cursor-1))

func preview():
	if selected<0:return
	var item=items[selected].duplicate(true)
	item.enabled=true
	var issue=Book.validate([item],ResourceLoader.load(HOMES,"",ResourceLoader.CACHE_MODE_IGNORE))
	if issue:note.text=issue
	else:play.emit(item)

func save_all():
	var issue=Book.validate(items,ResourceLoader.load(HOMES,"",ResourceLoader.CACHE_MODE_IGNORE))
	if issue:
		note.text=issue
		return
	if revision.is_empty() or revision!=FileAccess.get_sha256(file):
		note.text="故事文件已被修改，请重新载入"
		return
	var next=Book.new()
	next.stories=items.duplicate(true)
	var tmp=file.get_base_dir().path_join(".episodes-%d.tres"%OS.get_process_id())
	var err=ResourceSaver.save(next,tmp)
	if err==OK:
		var check=ResourceLoader.load(tmp,"",ResourceLoader.CACHE_MODE_IGNORE)
		if not check is Book or check.stories!=items:err=ERR_INVALID_DATA
	if err==OK:err=DirAccess.rename_absolute(tmp,file)
	if err!=OK:
		if FileAccess.file_exists(tmp):DirAccess.remove_absolute(tmp)
		note.text="写入失败  "+error_string(err)
		return
	revision=FileAccess.get_sha256(file)
	dirty=false
	refresh()
	note.text="已保存 %d 篇    ·    下次启动游戏生效"%items.size()
