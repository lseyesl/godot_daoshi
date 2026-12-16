@tool
extends RefCounted

const DATA="res://scenes/interiors/residents.tres"
const Records=preload("res://scenes/interiors/residents.gd")
const PLAN=preload("res://terrain/plan.gd")
const SOURCES=["res://scenes/parts","res://scenes/temple_parts","res://scenes/buildings"]
const SPECIAL={1:"客栈",2:"更楼",3:"封门铺",4:"染坊",5:"水磨坊",6:"纸灯户",7:"沈氏祠",15:"旧戏台",30:"纸扎铺",31:"义庄"}
const ROOM="res://scenes/interiors/room.gd"
const KEEPS="res://scenes/interiors/keepsakes.gd"
const COMMON={"案几":"desk","油灯":"lamp","线装簿":"book","挂轴":"scroll","地板与梁柱":"frame","九灯纸":"paper","陶罐":"jar","后壁机关":"panel","深宅祭堂":"hall"}
const GROUPS=["街屋","调查物","室内陈设","城镇组件","寺院组件","建筑","全部"]
var data
var path:String
var revision:String
var items:Array=[]
var houses:Dictionary={}
var refs:Dictionary={}

func _init(file:=DATA):
	path=file
	refresh()

func refresh():
	data=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
	revision=FileAccess.get_sha256(path)
	items.clear()
	houses.clear()
	refs.clear()
	if not data is Records:return
	for plot in PLAN.BUILDINGS:
		var id=plot.id
		var row=data.row(id)
		var title=SPECIAL.get(id,"民居")
		var source=ROOM
		if id==1:source="res://scenes/inn_quarter.tscn"
		elif id==30:source="res://scenes/buildings/paper_workshop.tscn"
		elif id!=3:source=DATA
		var label="%02d   %s"%[id,title]
		if not row.is_empty():label+="  ·  "+row[1]
		var e=add(0,label,source,id)
		e.search+=" "+str(row)+" "+str(id)
		if row:e.search+=" "+Records.TYPES[row[0]]
		houses[id]=e
	for key in Records.TYPES:add(1,Records.TYPES[key],KEEPS,0,key)
	for key in COMMON:add(2,key,ROOM if COMMON[key]!="hall" else "res://scenes/interiors/deep_house.gd",0,COMMON[key])
	for i in SOURCES.size():scan(SOURCES[i],3+i)
	for folder in ["res://scenes","res://scripts"]:collect_refs(folder)

func add(group:int,label:String,source:String,lot:=0,key:=""):
	var e={"group":group,"label":label,"source":source,"lot":lot,"key":key,"search":label+" "+source+" "+key}
	items.append(e)
	return e

func scan(folder:String,group:int):
	for f in DirAccess.get_files_at(folder):
		if not f.ends_with(".tscn"):continue
		var key=f.get_basename()
		add(group,Names.ZH.get(key,key),folder.path_join(f),0,key)
	for child in DirAccess.get_directories_at(folder):scan(folder.path_join(child),group)

const Names=preload("names.gd")
func collect_refs(folder:String):
	for f in DirAccess.get_files_at(folder):
		if f.get_extension() not in ["gd","tscn"]:continue
		var file=folder.path_join(f)
		for part in FileAccess.get_file_as_string(file).split('"'):
			if part.begins_with("res://") and part.ends_with(".tscn"):
				if not refs.has(part):refs[part]=[]
				if file not in refs[part]:refs[part].append(file)
	for child in DirAccess.get_directories_at(folder):collect_refs(folder.path_join(child))

func find(group:int,term:String)->Array:
	term=term.strip_edges()
	return items.filter(func(e):return (group==6 or e.group==group) and (term.is_empty() or e.search.containsn(term)))

func related(e)->Array:
	var result=[]
	if e.group==0:
		for chain in Records.LINKS:
			if e.lot in chain:
				for id in chain:
					if id!=e.lot and id not in result:result.append(id)
	for id in Records.LOTS:
		var kind=data.row(id)[0]
		if e.group==1 and kind==e.key:result.append(id)
		if e.group==0 and id!=e.lot and id not in result and Records.LOTS.has(e.lot) and kind==data.row(e.lot)[0]:result.append(id)
		if e.group==2 and e.key in ["desk","lamp","book","scroll","frame"]:result.append(id)
	if e.group==2:result.append(3)
	return result

func save(id:int,value:Array)->String:
	if not Records.LOTS.has(id) or not Records.valid(value):return "请填写名称和两段单行文字。名称最多 16 字，每段最多 40 字。"
	if revision.is_empty() or FileAccess.get_sha256(path)!=revision:return "数据已被其他窗口修改，请先重新载入。"
	var next=data.duplicate(true)
	if value==Records.LOTS[id]:next.edits.erase(id)
	else:next.edits[id]=value.duplicate()
	var temp=path.get_base_dir().path_join(".resident-%s.tres"%OS.get_process_id())
	var err=ResourceSaver.save(next,temp)
	if err==OK:
		var check=ResourceLoader.load(temp,"",ResourceLoader.CACHE_MODE_IGNORE)
		if not check is Records or check.edits!=next.edits:err=ERR_INVALID_DATA
	if err==OK:err=DirAccess.rename_absolute(temp,path)
	if err!=OK:
		if FileAccess.file_exists(temp):DirAccess.remove_absolute(temp)
		return "保存失败  "+error_string(err)
	refresh()
	return ""

static func visual(key:String)->MeshInstance3D:
	if not Records.TYPES.has(key):return null
	var mesh=preload("res://scenes/parts/joinery/timber.gd").new()
	var props=preload("res://scenes/parts/joinery/frontage.gd").new(Transform3D.IDENTITY,4.,11,0,false,false)
	props.kit=mesh
	var keepsake=preload("res://scenes/interiors/keepsakes.gd").new()
	keepsake.furnish(mesh,{"lot":11,"width":1.52,"depth":1.62},props,key,0.)
	var item=MeshInstance3D.new()
	item.name="Keepsake_"+key
	item.mesh=mesh.finish()
	return item

static func depends(path:String,target:String,visited:Dictionary)->bool:
	if path==target:return true
	if visited.has(path):return false
	visited[path]=true
	for raw in ResourceLoader.get_dependencies(path):
		var ref=raw.split("::")[-1]
		if ref.begins_with("uid://"):ref=ResourceUID.get_id_path(ResourceUID.text_to_id(ref))
		if ref.ends_with(".tscn") and depends(ref,target,visited):return true
	return false

func export_csv(target:String,entries:Array)->Error:
	var output=FileAccess.open(target,FileAccess.WRITE)
	if not output:return FileAccess.get_open_error()
	output.store_string("\ufeff")
	output.store_csv_line(["类别","地块","名称","造型或标识","白天观察","夜间观察","来源","关联地块或直接引用"])
	for e in entries:
		var row=data.row(e.lot)
		var uses=refs.get(e.source,[]) if e.group>=3 else related(e)
		var labels=PackedStringArray()
		for ref in uses:labels.append(str(ref))
		var fields=PackedStringArray([GROUPS[e.group],str(e.lot) if e.lot else "",e.label,row[0] if row else e.key,row[2] if row else "",row[3] if row else "",e.source," / ".join(labels)])
		for i in fields.size():
			if fields[i].left(1) in ["=","+","-","@"]:fields[i]="'"+fields[i]
		output.store_csv_line(fields)
	output.flush()
	var err=output.get_error()
	output.close()
	return err
