extends RefCounted
## A visit is temporary. Only a change made out of sight is a run milestone.
const SLOTS={32:"rack",35:"tea",36:"bed",41:"linen"}
const Timber=preload("res://scenes/parts/joinery/timber.gd")
const Goods=preload("res://scenes/interiors/soft_goods.gd")
const KEY="departure_traces"
var pending:={}
var dwelling:=0
var elapsed:=0.

static func valid(data)->bool:
	if not data is Dictionary:return false
	for id in data:
		if not id is int or not SLOTS.has(id) or not data[id] is bool or not data[id]:return false
	return true

func restore(town):
	pending.clear()
	dwelling=0
	elapsed=0.
	for id in SLOTS:
		var h=town.dwellings.homes.get(id)
		if h and h.content:dress(town,h)

func advance(town,dt:float):
	var homes=town.dwellings
	var id:int=homes.inside
	if id!=dwelling:
		dwelling=id
		elapsed=0.
	if not SLOTS.has(id) and pending.is_empty():return
	if not town.arrived or not town.allow_anomalies() or town.has_meta("director_session") or town.discovery_reserved() or town.episodes.active_lot or town.inner.age>=0.:return
	var done:Dictionary=town.state.run.get(KEY,{})
	if id:
		if SLOTS.has(id) and not done.has(id) and homes.homes[id].content:
			elapsed+=dt
			if elapsed>=1.2:pending[id]=true
		return
	if pending.is_empty():return
	var pos:Vector3=town.player.global_position
	for lot in pending.keys():
		var h=homes.homes[lot]
		var door:Vector3=h.to_global(Vector3(h.entry,.2,0))
		if pos.distance_to(door)<3.5:continue
		# With an open sightline wait for the player to turn away or stream out.
		if h.content and not behind(town.player.camera,h):continue
		pending.erase(lot)
		done[lot]=true
		town.state.run[KEY]=done
		if h.content:dress(town,h)

func behind(camera:Camera3D,h)->bool:
	for x in [-h.width*.5,h.width*.5]:
		for z in [0.,h.depth]:
			for y in [.18,2.]:
				if not camera.is_position_behind(h.to_global(Vector3(x,y,z))):return false
	return true

func dress(town,h):
	if not SLOTS.has(h.lot):return
	var room=h.content
	var old=room.get_node_or_null("DepartureTrace")
	if old:old.free()
	if not town.allow_anomalies() or room.furniture_names.is_empty():return
	var returned:bool=town.state.run.get(KEY,{}).has(h.lot)
	if not returned and h.lot!=41:return
	for item in room.layout_items:
		if item.type!=SLOTS[h.lot]:continue
		var m=Timber.new()
		var deeper:bool=returned and town.cycle>0
		match h.lot:
			32:sleeve(m,item.rect.size.x,deeper)
			35:setting(m,deeper)
			36:shoes(m,deeper)
			41:knot(m,item.rect.size.x,returned,deeper)
		var trace=MeshInstance3D.new()
		trace.name="DepartureTrace"
		trace.mesh=m.finish()
		var c=item.rect.get_center()
		trace.position=Vector3(c.x,.184,c.y)
		room.add_child(trace)
		return

func setting(m,deeper:bool):
	var kit=preload("res://scenes/interiors/furniture_kit.gd").new(m,"net",2)
	var p=Vector3(-.036,.655,.225)
	kit.turned(p,[Vector2.ZERO,Vector2(.035,0),Vector2(.038,.014),Vector2(.076,.081),Vector2(.07,.085),Vector2(.034,.022),Vector2(0,.022)],["744734","b39354","bbc6b6","365963","e4d9b9","d5cba6"])
	for j in 2:m.box(Vector3(.16,.662,.219+j*.023),Vector3(.224,.014,.011),"87442b")
	if deeper:
		kit.turned(p+Vector3.UP*.059,[Vector2(.054,0),Vector2(.04,.026),Vector2(0,.035)],["e1cba5","fff1cb"])
		for i in 7:m.box(p+Vector3(.027*sin(i),.094,.022*cos(i)),Vector3(.013,.007,.009),"fff4d5")

func shoes(m,deeper:bool):
	var finish=preload("res://scenes/interiors/household_finishes.gd").new(m)
	for s in [-1,1]:
		finish.slipper(Vector3(.35+s*.082,.011,-.288),PI*.5)
		if deeper:finish.slipper(Vector3(-.085+s*.082,.011,-.288),-PI*.5)

func sleeve(m,w:float,deeper:bool):
	# The reveal is on the left side of the sliding wardrobe.
	var p=Vector3(-w*.5+.178,1.407,.218)
	var cloth=Goods.new(m)
	cloth.drape(p,Vector3.BACK,.181,.097,.63,"ddd0ad","83322c",.71)
	if deeper:
		cloth.drape(p+Vector3(-.033,.016,.068),Vector3.BACK,.063,.127,.90,"a0352b","c69552",.54)

func knot(m,w:float,returned:bool,deeper:bool):
	var hook=Vector3(-w*.21,.52+.848,-.056)
	var p=hook+Vector3(.88 if returned else -.255,0,-.03)
	m.box(p,Vector3(.052,.052,.079),"9e432d")
	for side in [-1,1]:
		m.box(p+Vector3(.043*side,0,-.017),Vector3(.061,.035,.03),"ac4935",.31*side)
		Goods.new(m).drape(p+Vector3(.019*side,0,-.018),Vector3.FORWARD,.032,0.,(.39 if deeper else .187)+side*.029,"963325","d6ac6e")
