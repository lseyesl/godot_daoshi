extends RefCounted
## A single previous passage. Never restore evidence, visits or quest credit into run.
const Timber=preload("res://scenes/parts/joinery/timber.gd")
const TIMES=["","白日","夜里","早晚都"]
const FIRST={"ledger":"先翻账簿","letter":"先取字条","old_lantern":"先取旧灯"}
var font:=SystemFont.new()

func _init():
	font.font_names=PackedStringArray(["Noto Serif CJK SC","SimSun","Songti SC"])
	font.fallbacks=[preload("res://assets/type/traveller.otf")]

func valid(town,save)->bool:
	var homes=town.dwellings.homes
	if save.run.has("last_door"):
		var id=save.run.last_door
		if not id is int or id==town.dwellings.SHOP or not homes.has(id) or not save.run.get("houses",{}).has(id):return false
	if not save.memory.has("previous"):return true
	var data=save.memory.previous
	if not data is Dictionary or not data.has_all(["door","seen","first"]):return false
	if save.memory.get("cycle",0)<1 or save.memory.get("imprint","") not in ["names","words"]:return false
	if not data.first is String or (data.first!="" and not FIRST.has(data.first)):return false
	if not data.door is int or data.door==town.dwellings.SHOP or (data.door!=0 and not homes.has(data.door)):return false
	if not data.seen is Dictionary:return false
	for lot in data.seen:
		if not lot is int or lot==town.dwellings.SHOP or not homes.has(lot):return false
		if not data.seen[lot] is int or data.seen[lot] not in [1,2,3]:return false
	return true

func record(town):
	var run=town.state.run
	var seen={}
	for id in run.get("houses",{}):
		var mask=run.houses[id].get("seen",0)
		if mask and id!=town.dwellings.SHOP:seen[id]=mask
	var items=run.get("items",{}).keys()
	town.state.memory.previous={"door":run.get("last_door",0),"seen":seen,
		"first":items.front() if not items.is_empty() else ""}

func previous(town)->Dictionary:
	return town.state.memory.get("previous",{})

func open_door(town,lot:int)->bool:
	return previous(town).get("door",0)==lot

func account(town)->String:
	var data=previous(town)
	if data.is_empty():return ""
	var action=FIRST.get(data.first,"")
	var note="抄下四个姓名" if town.inner.memory=="names" else "认下挂灯一事"
	return ("，".join([action,note]) if action else note)+"。"

func margin(town)->String:
	var seen=previous(town).seen
	if seen.is_empty():return "末行的墨还湿着。字是我的。"
	var lot=seen.keys().back()
	var item=town.dwellings.RECORDS.row(lot)[1]
	return "%s查过%s。共访%d户。"%[TIMES[seen[lot]],item,seen.size()]

func recollection(town,lot:int)->String:
	var mask=previous(town).get("seen",{}).get(lot,0)
	if not mask:return ""
	var hour=TIMES[mask]
	if town.cycle==1:return "木牌背面写着「沈道长，您%s来过。」"%hour
	return "木牌背面换了字「阿照，给你留了座。」" if town.cycle==2 else "木牌背面只剩两字「归家」。"

func dress(town,h):
	var room=h.content
	if not room:return
	var old=room.get_node_or_null("GuestTag")
	var known=previous(town).get("seen",{}).has(h.lot)
	if old and not known:old.free()
	if not known or old:return
	# Hang beside the scroll, clear of the movable shutter and the investigation prop.
	var wood=Timber.new()
	wood.box(Vector3(0,.3,0),Vector3(.019,.27,.018),"812f26")
	wood.box(Vector3.ZERO,Vector3(.17,.39,.036),"592d1b")
	wood.box(Vector3(0,0,-.022),Vector3(.145,.36,.012),"d4ad6c")
	wood.box(Vector3(0,-.21,0),Vector3(.05,.055,.046),"a23323",PI*.25)
	for i in range(-3,4):
		wood.box(Vector3(i*.012,-.32,0),Vector3(.011,.18-abs(i)*.012,.018),"86291e",i*.031)
	var tag=MeshInstance3D.new()
	tag.name="GuestTag"
	tag.mesh=wood.finish()
	room.add_child(tag)
	tag.position=Vector3(room.scroll_x+.28,2.096,h.depth-.311)
	tag.rotation.z=.065
	var label=Label3D.new()
	label.text="沈\n照"
	label.font=font
	label.font_size=64
	label.pixel_size=.00178
	label.outline_size=0
	label.modulate=Color("38231b")
	label.rotation.y=PI
	label.position.z=-.032
	tag.add_child(label)
