@tool
extends EditorPlugin
const Lib=preload("library.gd")
const Studio=preload("studio.gd")
const Preset=preload("preset.gd")
const NAMES={"blend":"贴图混合","vertex_mix":"顶点色保留","relief":"法线强度","rough":"粗糙度","metres":"重复米数","angle":"旋转 °","wet":"固定湿润","puddle":"积水响应","moss":"苔藓","stain":"污渍","aging":"老化","damage":"破损","wear":"风化","variation":"斑驳种子"}
var lib
var panel:HBoxContainer
var viewport:SubViewport
var studio
var holder:SubViewportContainer
var search:LineEdit
var category:OptionButton
var items:ItemList
var form:VBoxContainer
var info:Label
var targets:Label
var status:Label
var shape:OptionButton
var light:OptionButton
var weather:OptionButton
var angle:SpinBox
var slots:OptionButton
var fields:OptionButton
var draft
var ids:Array
var choices:=[]
var custom_id:LineEdit
var custom_name:LineEdit

func add(parent,node):
	parent.add_child(node)
	return node

func label(parent,s:String):
	var l=add(parent,Label.new())
	l.text=s
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l

func button(parent,s:String,callback:Callable):
	var b=add(parent,Button.new())
	b.text=s
	b.pressed.connect(callback)
	return b

func option(parent,values:Array,callback:Callable):
	var o=add(parent,OptionButton.new())
	for s in values:o.add_item(s)
	o.item_selected.connect(func(_i):callback.call())
	return o

func column(width:int):
	var box=add(panel,VBoxContainer.new())
	box.custom_minimum_size.x=width
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return box

func number(parent,v,low,high,step,callback:Callable):
	var box=add(parent,SpinBox.new())
	box.min_value=low
	box.max_value=high
	box.step=step
	box.value=v
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.value_changed.connect(callback)
	return box

func _enter_tree():
	panel=HBoxContainer.new()
	panel.custom_minimum_size.y=340
	panel.name="MaterialLibraryPanel"
	var left=column(185)
	search=add(left,LineEdit.new())
	search.placeholder_text="名称 / ID / 标签"
	search.text_changed.connect(func(_s):filter_list())
	category=option(left,[],filter_list)
	items=add(left,ItemList.new())
	items.fixed_icon_size=Vector2i(42,42)
	items.size_flags_vertical=Control.SIZE_EXPAND_FILL
	items.item_selected.connect(select_item)
	button(left,"刷新材质库",refresh)
	button(left,"新建空白预设",blank)
	var center=column(244)
	var row=add(center,HBoxContainer.new())
	shape=option(row,["球体","平面","墙角","梁柱"],preview)
	light=option(row,["日间","夜间"],preview)
	weather=option(row,["当前","雨中","雨后","干燥"],preview)
	holder=add(center,SubViewportContainer.new())
	holder.size_flags_vertical=Control.SIZE_EXPAND_FILL
	holder.stretch=true
	angle=number(center,20,-180,180,1,func(_v):preview())
	angle.prefix="视角 °"
	info=label(center,"")
	var edit=column(208)
	var scroll=add(edit,ScrollContainer.new())
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	form=add(scroll,VBoxContainer.new())
	form.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button(edit,"恢复预设默认值",reset)
	var right=column(246)
	slots=option(right,[],audit)
	fields=option(right,[],audit)
	var report=add(right,ScrollContainer.new())
	report.size_flags_vertical=Control.SIZE_EXPAND_FILL
	targets=label(report,"")
	targets.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button(right,"读取所选实例参数",read_instance)
	button(right,"应用到所选槽位",apply_selection)
	var save_row=add(right,HBoxContainer.new())
	custom_id=add(save_row,LineEdit.new())
	custom_name=add(save_row,LineEdit.new())
	custom_id.placeholder_text="新 ID"
	custom_name.placeholder_text="中文名"
	for edit_box in [custom_id,custom_name]:edit_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button(right,"另存为新预设",save_copy)
	status=label(right,"")
	add_control_to_bottom_panel(panel,"材质库")
	panel.visibility_changed.connect(visibility)
	EditorInterface.get_selection().selection_changed.connect(selection)
	visibility()

func _exit_tree():
	EditorInterface.get_selection().selection_changed.disconnect(selection)
	panel.visibility_changed.disconnect(visibility)
	release_preview()
	remove_control_from_bottom_panel(panel)
	panel.free()

func release_preview():
	if is_instance_valid(viewport):viewport.free()
	viewport=null
	studio=null

func visibility():
	if not panel.is_visible_in_tree():
		release_preview()
		return
	if not viewport:
		viewport=add(holder,SubViewport.new())
		viewport.own_world_3d=true
		viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		studio=add(viewport,Studio.new())
	if not lib:refresh()
	else:
		selection()
		preview()

func refresh():
	lib=Lib.new()
	category.clear()
	category.add_item("全部分类")
	var cats:=[]
	for p in lib.presets.values():
		if not cats.has(p.category):
			cats.append(p.category)
			category.add_item(p.category)
	status.text="\n".join(lib.conflicts)
	filter_list()
	selection()

func filter_list():
	items.clear()
	ids=lib.search(search.text,category.text if category.selected>0 else "")
	for id in ids:
		var p=lib.presets[id]
		var thumb=Lib.ROOT+"thumbnails/"+id+".png"
		items.add_item(p.title,load(thumb) if ResourceLoader.exists(thumb) else p.albedo)
	if not ids.is_empty():
		items.select(0)
		select_item(0)
	else:
		draft=null
		info.text="没有匹配的预设"
		for c in form.get_children():c.free()
		if studio:
			for c in studio.props.get_children():c.free()
			viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func select_item(index:int):
	draft=lib.presets[ids[index]].duplicate(false)
	draft.parameters=draft.parameters.duplicate()
	build_form()
	preview()

func blank():
	items.deselect_all()
	draft=Preset.new()
	draft.source="用户贴图"
	custom_id.clear()
	custom_name.clear()
	build_form()
	preview()

func reset():
	if not draft:return
	if draft.id.is_empty():blank()
	else:select_item(ids.find(draft.id))

func row_for(title:String):
	var row=add(form,HBoxContainer.new())
	label(row,title).custom_minimum_size.x=92
	return row

func change(key:String,value):
	draft.parameters[key]=value
	preview()

func build_form():
	for child in form.get_children():child.free()
	label(form,"本次副本 · 不改共享原件")
	var color=add(row_for("色调"),ColorPickerButton.new())
	color.color=draft.parameters.get("tint",Color.WHITE)
	color.edit_alpha=false
	color.custom_minimum_size.x=60
	color.color_changed.connect(func(v):change("tint",v))
	var projection=add(row_for("投影"),OptionButton.new())
	for s in ["UV","局部","世界"]:projection.add_item(s)
	projection.select(draft.parameters.get("mapping",2))
	projection.item_selected.connect(func(i):change("mapping",i))
	for i in 2:
		number(row_for(["偏移 U","偏移 V"][i]),draft.parameters.get("shift",Vector2.ZERO)[i],-10,10,.01,offset_changed.bind(i))
	for key in NAMES:
		var kind=draft.parameters.get("kind",0)
		if key=="puddle" and kind!=0:continue
		if key=="damage" and kind!=2:continue
		if key=="relief" and not draft.normal_gl and kind!=3:continue
		if key=="blend" and not draft.albedo and kind!=3:continue
		var limits={"metres":[.1,40,.05],"angle":[-180,180,1],"variation":[0,65535,1]}.get(key,[0,1,.01])
		var fallback={"blend":1.,"vertex_mix":1.,"relief":.35,"rough":.8,"metres":1.,"variation":17}
		number(row_for(NAMES[key]),draft.parameters.get(key,fallback.get(key,0)),limits[0],limits[1],limits[2],numeric.bind(key))
	for key in ["albedo","normal_gl","roughness"]:
		var picker=add(row_for({"albedo":"基础色","normal_gl":"GL 法线","roughness":"粗糙度图"}[key]),EditorResourcePicker.new())
		picker.base_type="Texture2D"
		picker.edited_resource=draft.get(key)
		picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		picker.resource_changed.connect(texture_changed.bind(key))

func numeric(v,key):
	change(key,int(v) if key=="variation" else v)

func offset_changed(v,index):
	var vec=draft.parameters.get("shift",Vector2.ZERO)
	vec[index]=v
	change("shift",vec)

func texture_changed(tex,key):
	draft.set(key,tex)
	if draft.parameters.get("kind")==3:
		draft.parameters.kind=0
		draft.category="自定义"
	draft.source="用户贴图 · 请核对各通道许可"
	build_form.call_deferred()
	preview()

func preview():
	if not studio or not draft:return
	info.text=draft.id+" · "+draft.source+"\n"+draft.channels()
	studio.preview(draft,shape.selected,angle.value,light.selected==1,weather.selected)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func save_copy():
	if not draft:return
	var new_id=custom_id.text.strip_edges()
	var copy=draft.duplicate(false)
	copy.title=custom_name.text.strip_edges()
	copy.id=new_id
	var path="res://materials/"+new_id+".tres"
	var err=lib.save_new(copy,path)
	if err!=OK:
		var conflict=lib.presets[new_id].resource_path if lib.presets.has(new_id) else path
		status.text="ID 或文件冲突 · "+conflict if err==ERR_ALREADY_EXISTS else "检查新 ID 和名称 · "+error_string(err)
		return
	EditorInterface.get_resource_filesystem().scan()
	search.text=new_id
	refresh()
	items.select(ids.find(new_id))
	select_item(ids.find(new_id))
	status.text="已保存 "+path

func selection():
	if not panel.is_visible_in_tree() or not lib:return
	var prev=slots.text
	slots.clear()
	var names:=[]
	for node in EditorInterface.get_selection().get_selected_nodes():
		for slot in Lib.slots(node):
			if not names.has(slot):
				names.append(slot)
				slots.add_item(slot)
	if prev in names:slots.select(names.find(prev))
	fields.clear()
	fields.add_item("固定参数")
	choices=[null]
	var root=EditorInterface.get_edited_scene_root()
	if root:
		for node in [root]+root.find_children("*","Node",true,false):
			if node.has_signal("baked") and node.has_method("set_surface_water") and "materials" in node:
				fields.add_item("跟随 · "+str(root.get_path_to(node)))
				choices.append(node)
	audit()

func audit():
	var valid:=[]
	var lines:=PackedStringArray()
	for node in EditorInterface.get_selection().get_selected_nodes():
		var why=Lib.reason(node,slots.text)
		if why=="":valid.append(node)
		lines.append(str(node.name)+"  "+slots.text+"  "+("可修改" if why=="" else "跳过 · "+why))
	targets.text="\n".join(lines) if lines.size() else "请选择场景节点"
	return valid

func read_instance():
	for node in audit():
		var mat=Lib.current(node,slots.text)
		if not mat or not mat.has_meta("ml_id"):continue
		var id=mat.get_meta("ml_id")
		search.text=id
		category.select(0)
		filter_list()
		if not ids.has(id):return
		items.select(ids.find(id))
		select_item(ids.find(id))
		draft.parameters.merge(mat.get_meta("ml_changes",{}),true)
		fields.select(maxi(0,choices.find(Lib.linked(node,slots.text))))
		build_form()
		preview()
		return
	status.text="所选槽位没有材质库实例"

func apply_selection():
	if not draft:return
	var nodes=audit()
	if nodes.is_empty():return
	var field=choices[fields.selected]
	if fields.selected>0 and not is_instance_valid(field):
		selection()
		status.text="影响节点已失效，请重新选择"
		return
	if draft.id.is_empty():
		status.text="请先另存为新预设"
		return
	var original=lib.presets[draft.id]
	for channel in ["albedo","normal_gl","roughness"]:
		if draft.get(channel)!=original.get(channel):
			status.text="贴图已变更，请先另存为新预设"
			return
	var changes:={}
	for k in draft.parameters:
		if original.parameters.get(k)!=draft.parameters[k]:changes[k]=draft.parameters[k]
	var mat=lib.get_material(draft.id,changes,field)
	var undo=get_undo_redo()
	undo.create_action("材质库 · "+draft.title,UndoRedo.MERGE_DISABLE,nodes[0])
	for node in nodes:
		undo.add_do_method(self,"write_slot",node,slots.text,mat,field)
		undo.add_undo_method(self,"write_slot",node,slots.text,Lib.current(node,slots.text),Lib.linked(node,slots.text))
	undo.commit_action()
	status.text="已应用 %d 个实例 · 可整体撤销"%nodes.size()

func write_slot(node,slot,mat,field):
	if is_instance_valid(node):Lib.assign(node,slot,mat,field if is_instance_valid(field) else null)
