@tool
extends PanelContainer
signal open_source(path:String)
signal place(path:String)
signal play_lot(id:int,night:bool)
const Catalog=preload("catalog.gd")
const GOLD=Color("edc792")
const PALE=Color("9cbdba")
var db=Catalog.new()
var group:=OptionButton.new()
var search:=LineEdit.new()
var list:=ItemList.new()
var stage=preload("stage.gd").new()
var kind:=OptionButton.new()
var title:=LineEdit.new()
var day:=TextEdit.new()
var night:=TextEdit.new()
var heading:=Label.new()
var counter:=Label.new()
var note:=Label.new()
var summary:=Label.new()
var location:=Label.new()
var links:=ItemList.new()
var tags:=LineEdit.new()
var story:=LineEdit.new()
var trigger:=OptionButton.new()
var target:=OptionButton.new()
var assign_bar:=HBoxContainer.new()
var attributes:=VBoxContainer.new()
var identity:=LineEdit.new()
var details:=VBoxContainer.new()
var field_title:=Label.new()
var save_button:Button
var add_button:Button
var play_button:Button
var mode:=OptionButton.new()
var shot:=OptionButton.new()
var filtered:Array=[]
var current:Dictionary={}
var drafts:Dictionary={}
var loading:=false
var confirm:=ConfirmationDialog.new()

func attach(parent,control,expand:=false):
	parent.add_child(control)
	if expand:
		if parent is HBoxContainer:control.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		else:control.size_flags_vertical=Control.SIZE_EXPAND_FILL
	return control

func caption(parent,text,color:=PALE):
	var line=Label.new()
	line.text=text
	line.modulate=color
	return attach(parent,line)

func button(parent,text,fn:Callable):
	var b=Button.new()
	b.text=text
	b.pressed.connect(fn)
	return attach(parent,b)

func _ready():
	var style=StyleBoxFlat.new()
	style.bg_color=Color("182127")
	style.set_content_margin_all(14.)
	add_theme_stylebox_override("panel",style)
	var font=SystemFont.new()
	font.font_names=PackedStringArray(["Noto Sans CJK SC","Microsoft YaHei","PingFang SC"])
	theme=Theme.new()
	theme.default_font=font
	theme.default_font_size=15
	var base=attach(self,VBoxContainer.new())
	var top=attach(base,HBoxContainer.new())
	caption(top,"归灯镇   /   住户与物件",GOLD).add_theme_font_size_override("font_size",21)
	attach(top,Control.new(),true)
	attach(top,counter)
	button(top,"导出筛选结果",export_rows)
	button(top,"刷新目录",reload_db)
	attach(base,HSeparator.new())
	var body=attach(base,HSplitContainer.new(),true)
	body.split_offset=-4096
	var left=attach(body,VBoxContainer.new())
	left.custom_minimum_size.x=215
	var rest=attach(body,HSplitContainer.new(),true)
	var center=attach(rest,VBoxContainer.new(),true)
	center.custom_minimum_size.x=245
	var scroll=attach(rest,ScrollContainer.new())
	scroll.custom_minimum_size.x=300
	scroll.size_flags_horizontal=Control.SIZE_SHRINK_END
	rest.split_offset=4096
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var right=attach(scroll,VBoxContainer.new())
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for col in [base,left,center,right]:col.add_theme_constant_override("separation",8)
	attach(left,group)
	for i in Catalog.GROUPS.size():
		group.add_item("%s   ·   %d"%[Catalog.GROUPS[i],db.find(i,"").size()])
	group.item_selected.connect(func(_i):filter_list())
	attach(left,search)
	search.placeholder_text="ID、标签、剧情、名称或路径"
	search.clear_button_enabled=true
	search.text_changed.connect(func(_t):filter_list())
	attach(left,list,true)
	list.add_theme_constant_override("v_separation",7)
	list.item_selected.connect(select)
	heading.modulate=GOLD
	heading.clip_text=true
	heading.add_theme_font_size_override("font_size",19)
	attach(center,heading)
	var tools=attach(center,HBoxContainer.new())
	for s in ["白天","夜间"]:mode.add_item(s)
	for s in ["近看","全屋","首层俯视"]:shot.add_item(s)
	for option in [mode,shot]:
		attach(tools,option)
		option.item_selected.connect(func(_i):render())
	button(tools,"复位",render)
	button(tools,"户型设置",func():open_source.emit(Catalog.Records.LAYOUT_SETTINGS.resource_path))
	attach(center,stage,true)
	stage.custom_minimum_size.y=160
	caption(center,"左键拖动旋转   ·   滚轮缩放",PALE)
	attach(center,summary)
	summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var actions=attach(center,HBoxContainer.new())
	play_button=button(actions,"到原镇试玩",launch)
	add_button=button(actions,"加入当前场景",insert)
	button(actions,"打开源文件",open)
	location.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	location.modulate=PALE
	attach(right,attributes)
	identity.editable=false
	var id_line=attach(attributes,HBoxContainer.new())
	caption(id_line,"资产 ID")
	attach(id_line,identity,true)
	attach(attributes,assign_bar)
	attach(assign_bar,target,true)
	for id in Catalog.Records.LOTS:
		target.add_item("%02d 号住宅"%id,id)
	button(assign_bar,"放入住宅草稿",assign_to_lot)
	tags.placeholder_text="标签，如 药铺、遗物"
	tags.max_length=96
	story.placeholder_text="所属剧情 ID，如 silk.thread"
	story.max_length=48
	for edit in [tags,story]:
		var line=attach(attributes,HBoxContainer.new())
		caption(line,"标签" if edit==tags else "剧情")
		attach(line,edit,true)
		edit.text_changed.connect(func(_s):changed())
	for entry in Catalog.Records.MODES:trigger.add_item(entry)
	trigger.tooltip_text="仅察看保留原行为，其余选项按户发送剧情入口事件"
	trigger.item_selected.connect(func(_i):changed())
	attach(attributes,trigger)
	attach(right,location)
	attach(right,details)
	caption(details,"调查物造型")
	attach(details,kind)
	for key in db.models:kind.add_item(db.models[key])
	kind.item_selected.connect(change_type)
	caption(details,"调查名称")
	attach(details,title)
	title.text_changed.connect(func(_s):changed())
	for edit in [day,night]:
		caption(details,"白天观察" if edit==day else "夜间观察")
		edit.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
		edit.custom_minimum_size.y=74
		attach(details,edit)
		edit.text_changed.connect(changed)
	var edits=attach(attributes,HBoxContainer.new())
	save_button=button(edits,"保存本户",save_row)
	button(edits,"放弃",discard)
	button(edits,"恢复初始",defaults)
	attach(right,field_title)
	field_title.modulate=GOLD
	attach(right,links,true)
	links.custom_minimum_size.y=105
	links.item_activated.connect(jump)
	attach(base,HSeparator.new())
	attach(base,note)
	note.clip_text=true
	note.modulate=GOLD
	add_child(confirm)
	confirm.dialog_text="刷新会放弃所有未保存的草稿。继续吗？"
	confirm.confirmed.connect(refresh)
	filter_list()

func export_rows():
	if filtered.is_empty():return
	var file="user://catalog-%s.csv"%Time.get_ticks_usec()
	if db.export_csv(file,filtered)!=OK:
		note.text="导出失败，请检查项目用户目录权限"
		return
	var full_path=ProjectSettings.globalize_path(file)
	note.text="已导出 %d 项已保存数据   %s"%[filtered.size(),full_path]
	OS.shell_show_in_file_manager(full_path)

func reload_db():
	if drafts.is_empty():refresh()
	else:confirm.popup_centered()

func refresh():
	drafts.clear()
	db.refresh()
	for i in Catalog.GROUPS.size():
		group.set_item_text(i,"%s   ·   %d"%[Catalog.GROUPS[i],db.find(i,"").size()])
	filter_list()

func filter_list(prefer=null):
	filtered=db.find(group.selected,search.text)
	list.clear()
	var index=0
	for i in filtered.size():
		var e=filtered[i]
		list.add_item(e.label)
		list.set_item_tooltip(i,e.source)
		if (prefer is String and e.uid==prefer) or (prefer is int and prefer>0 and e.lot==prefer):index=i
	counter.text="%d / %d 项    "%[filtered.size(),db.items.size()]
	if filtered.is_empty():
		current={}
		heading.text="未找到匹配内容"
		for node in [attributes,details,links,stage,play_button,add_button]:node.hide()
		location.text=""
		field_title.text=""
		summary.text=""
		note.text="请更换关键词或分类"
		return
	list.select(index)
	select(index)
	list.ensure_current_is_visible()

func select(i):
	current=filtered[i]
	var id=current.lot
	loading=true
	var editable=db.data.LOTS.has(id)
	details.visible=editable
	play_button.visible=id>0
	add_button.visible=current.group>=3 or current.group==1
	add_button.text="加入静态陈设" if current.group==1 else "加入当前场景"
	shot.disabled=not editable
	location.text=current.source
	heading.text=current.label
	attributes.show()
	identity.text=current.uid
	identity.tooltip_text=current.uid+"  ·  "+db.behavior(current)
	assign_bar.visible=db.assignable(current)
	save_button.text="保存本户" if editable else "保存资产"
	trigger.visible=editable
	fill_entry(drafts.get(current.uid,saved(current)))
	loading=false
	stage.show()
	links.show()
	links.clear()
	if current.group>=3:
		field_title.text="直接引用   ·   双击打开"
		for lot in db.uses(current):
			links.add_item("住宅  "+db.houses[lot].label)
			links.set_item_metadata(links.item_count-1,lot)
		for path in db.placements.get(current.source,[]):
			links.add_item(path.get_slice("#",0).get_file().get_basename()+"  ·  "+path.get_slice("#",1))
			links.set_item_tooltip(links.item_count-1,path)
			links.set_item_metadata(links.item_count-1,path.get_slice("#",0))
		for file in db.refs.get(current.source,[]):
			links.add_item(file.get_file())
			links.set_item_metadata(links.item_count-1,file)
	else:
		field_title.text="关联及同类住宅   ·   双击跳转"
		for lot in db.related(current):
			var tag=""
			if editable:
				tag="同类"
				for chain in Catalog.Records.LINKS:
					if id in chain and lot in chain:tag="线索"
			links.add_item(tag+"  "+db.houses[lot].label)
			links.set_item_metadata(links.item_count-1,lot)
	render()
	status()

func saved(e):
	return {"row":db.data.row(e.lot),"info":e.info}

func status():
	save_button.disabled=not drafts.has(current.uid)
	note.text="草稿 %d 项    ·    保存只写入当前项，关闭前请保存"%drafts.size() if drafts else "浏览模式    ·    原镇试玩独立运行，不读写正式存档"

func fill_entry(entry):
	tags.text=entry.info.tags
	story.text=entry.info.story
	trigger.select(entry.info.mode)
	var row=entry.row
	if row.is_empty():return
	kind.select(db.models.keys().find(row[0]))
	title.text=row[1]
	day.text=row[2]
	night.text=row[3]

func change_type(i):
	if loading:return
	title.text=kind.get_item_text(i)
	changed()
	render()

func changed():
	if loading or current.is_empty():return
	var row=[]
	if details.visible:row=[db.models.keys()[kind.selected],title.text,day.text,night.text]
	var info={"tags":tags.text.strip_edges(),"story":story.text.strip_edges(),"mode":trigger.selected}
	var draft={"row":row,"info":info}
	if draft==saved(current):drafts.erase(current.uid)
	else:drafts[current.uid]=draft
	if row:heading.text=current.label.get_slice("  ·  ",0)+"  ·  "+row[1]+("（草稿）" if drafts.has(current.uid) else "")
	status()

func assign_to_lot():
	if current.is_empty() or not db.assignable(current):return
	var id=target.get_selected_id()
	if drafts.has(current.uid):
		note.text="请先保存或放弃当前资产草稿，再放入住宅"
		return
	var house=db.houses[id]
	if drafts.has(house.uid):
		note.text="目标住宅有草稿，请先保存或放弃该户草稿"
		return
	var entry=saved(house).duplicate(true)
	entry.row[0]=current.key
	entry.row[1]=current.label
	if entry.info.story.is_empty():entry.info.story=current.info.story
	if entry!=saved(house):drafts[house.uid]=entry
	group.select(0)
	search.clear()
	filter_list(id)
	note.text="已预览 %02d 号住宅，原昼夜文案保留。核对文案和触发方式后保存。"%id

func discard():
	drafts.erase(current.uid)
	select(list.get_selected_items()[0])

func defaults():
	loading=true
	fill_entry({"row":Catalog.Records.LOTS.get(current.lot,[]),"info":db.initial(current)})
	loading=false
	changed()
	render()

func save_row():
	var uid=current.uid
	if not drafts.has(uid):return
	var draft=drafts[uid]
	var error=db.store_entry(current,draft.row,draft.info)
	if error!="":
		note.text=error
		return
	drafts.erase(uid)
	search.clear()
	filter_list(uid)
	note.text="已保存 %s   ·   剩余 %d 项草稿"%[uid,drafts.size()]

func render():
	if current.is_empty():return
	var id=current.lot
	var row=drafts.get(current.uid,saved(current)).row
	heading.text=current.label
	if row and drafts.has(current.uid):
		heading.text=current.label.get_slice("  ·  ",0)+"  ·  "+row[1]+"（草稿）"
	stage.setup(current,row,mode.selected==1,shot.selected>0,shot.selected==2)
	var size=stage.measured
	summary.text="%.2f × %.2f × %.2f 米    ·    "%[size.x,size.y,size.z]
	if current.group==1:summary.text+="静态复用不附带碰撞和调查逻辑"
	elif current.group>=3:summary.text+="独立场景，可实例化"
	elif id in [1,30]:summary.text+="手工场景，请打开源文件修改"
	elif stage.furniture_names!="":summary.text+=stage.layout_style+" · "+stage.furniture_names
	else:summary.text+=stage.layout_style+" · 陈设预览，墙体与光照以原镇为准"

func jump(index):
	var dest=links.get_item_metadata(index)
	if dest is int:
		group.select(0)
		search.clear()
		filter_list(dest)
	else:open_source.emit(dest)

func open():
	if not current.is_empty():open_source.emit(current.source)

func insert():
	if current.is_empty():return
	if current.group>=3:place.emit(current.source)
	if current.group==1:place.emit(current.key)

func launch():
	if current.is_empty() or not current.lot:return
	if drafts.has(current.uid):
		note.text="试玩使用已保存数据，请先保存或放弃本户草稿"
		return
	play_lot.emit(current.lot,mode.selected==1)
