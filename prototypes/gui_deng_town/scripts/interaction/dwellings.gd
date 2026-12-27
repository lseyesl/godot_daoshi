extends RefCounted
## Town-specific routing. No reference from the reusable shell back to story state.
const RECORDS=preload("res://scenes/interiors/residents.tres")
signal trace_checked(lot:int,asset_id:String,night:bool)
signal story_entered(story_id:String,lot:int,asset_id:String,night:bool)
const ROOM="res://scenes/interiors/room.tscn"
const HALL="res://scenes/interiors/deep_house.tscn"
const SHOP=3
const OFFSET=Vector3.UP*68.
var homes:Dictionary
var buildings_in_order:Array
var departures=preload("res://scripts/runtime/departure_traces.gd").new()
var inside:=0
var hall:Node3D
var near_homes:=[]
var voice:=AudioStreamPlayer3D.new()
var rain:=preload("res://addons/weather_system/weather.gd").new()
var resources:={}
var waiting:={}
var inn_upper:Node3D
var reading:=0
var read_time:=0.


# Packed before story decorations, so each visit gets fresh nodes, lights,
# collisions and hooks. Keep one small working set per town, never global.
const CACHE_LIMIT=16
var templates:={}
var next_prefetch:=0
const MOUNT_RADIUS := 12.
const RETAIN_RADIUS := 16.
const XR_SEALED_RADIUS := 7.
const XR_PREFETCH_FRAMES := 4
var _anchor := Vector3.INF
var _candidates := []

# House shells are fixed between bind and the shop's vertical transfer. The
# retention band leaves four metres of travel before a skipped house can enter
# the loading radius. Rebuild in authored order and evict after teleports too.
func _nearby(at:Vector3) -> Array:
	const PAD := RETAIN_RADIUS - MOUNT_RADIUS
	if at.distance_squared_to(_anchor) >= PAD * PAD:
		_anchor=at
		_candidates.clear()
		for h in buildings_in_order:
			if h.content or (hall and h.lot==SHOP) or at.distance_squared_to(h.global_position)<=RETAIN_RADIUS*RETAIN_RADIUS:
				_candidates.append(h)
	return _candidates

func load_room(h):
	var row=RECORDS.row(h.lot)
	var key=h.lot
	var cached=templates.get(key)
	if cached:
		templates.erase(key)
		if cached.row==row:
			templates[key]=cached
			h.content=cached.scene.instantiate()
			h.add_child(h.content)
			h.content.resume(h)
			return
	h.content=resources[ROOM].instantiate()
	h.add_child(h.content)
	h.content.furnish(h,row)
	if key==SHOP:return
	for child in h.content.find_children("*","",true,false):
		child.owner=h.content
	var packed=PackedScene.new()
	if packed.pack(h.content)!=OK:return
	if templates.size()>=CACHE_LIMIT:templates.erase(templates.keys()[0])
	templates[key]={"row":row.duplicate(true),"scene":packed}

func bind(town,buildings):
	_anchor=Vector3.INF
	templates.clear()
	homes=buildings
	buildings_in_order=homes.values()
	inn_upper=town.get_node_or_null("Town/Architecture/Loft")
	town.add_child(voice)
	# Finish pending room loads before the scene releases the resident resources.
	town.tree_exiting.connect(finish_requests, CONNECT_ONE_SHOT)
	voice.stream=preload("res://assets/foley/creak.ogg")
	voice.volume_db=-13.
	rain.name="StreetRain"
	rain.listener_path=NodePath("../Player")
	town.add_child(rain)
	rain.set_process(false)
	# Start loading the shared room and finish resources before the first doorway.
	# Individual interiors still stream only within the existing distance threshold.
	request(ROOM)
	advance(town)

func finish_requests():
	for path in waiting:
		ResourceLoader.load_threaded_get(path)
	waiting.clear()

func request(path:String):
	if resources.has(path) or waiting.has(path):return
	if ResourceLoader.load_threaded_request(path,"PackedScene")==OK:
		waiting[path]=true

func recorded(town)->bool:
	return town.state.run.get("houses",{}).get(SHOP,{}).get("paper",false)

# Interactive play builds at most one speculative interior per rendered frame. Keep
# advance() synchronous for capture tools, checkpoints and editor callers.
func stream(town):
	advance(town,true)

func mount_room(town,h):
	load_room(h)
	departures.dress(town,h)
	town.passage.dress(town,h)
	if h.content.slip:h.content.slip.visible=not recorded(town)
	h.content.illuminate(not town.state.run.get("houses",{}).get(h.lot,{}).get("dark",false))

func _lights(h,occupied:bool,gap:float):
	var room=h.content
	var lit:bool=room.flame.visible
	if room.bounce:room.bounce.visible=lit and occupied
	room.lamp.visible=lit and (occupied or (h.opened or h.vented) and gap<49.)

func advance(town,stagger:=false):
	if not resources.has(ROOM):request(ROOM)
	for path in waiting.keys():
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		var scene=ResourceLoader.load_threaded_get(path)
		if scene is PackedScene:resources[path]=scene
		waiting.erase(path)
	inside=0
	near_homes.clear()
	var at:Vector3=town.player.global_position
	var nearest=null
	var best=INF
	var frame:=Engine.get_process_frames()
	var xr_streaming:bool=stagger and town.player.xr!=null
	if not stagger:_anchor=Vector3.INF
	for h in (_nearby(at) if stagger else buildings_in_order):
		var gap:=at.distance_squared_to(h.global_position)
		var current:bool=hall!=null and h.lot==SHOP
		if not current and gap>RETAIN_RADIUS*RETAIN_RADIUS:
			if h.content:
				h.content.queue_free()
				h.content=null
			continue
		if gap>MOUNT_RADIUS*MOUNT_RADIUS and not current:
			if h.content:_lights(h,false,gap)
			continue
		near_homes.append(h)
		if h.lot==SHOP:request(HALL)
		var p:Vector3=h.to_local(at)
		var occupied:bool=current or h.contains(p)
		if not h.content and resources.has(ROOM):
			if stagger and not occupied and not h.at_door(p):
				# Reinstantiating a cached room also costs CPU and attaches
				# physics nodes. Share the budget across all catch-up ticks.
				if frame<next_prefetch:continue
				if xr_streaming and not h.opened and not h.vented and gap>XR_SEALED_RADIUS*XR_SEALED_RADIUS:continue
				if gap<best:
					best=gap
					nearest=h
				continue
			mount_room(town,h)
			if stagger:next_prefetch=maxi(next_prefetch,frame+1)
		if occupied:inside=h.lot
		if current:
			h.rear.disabled=h.content.slide==1.
		if h.content:_lights(h,occupied,gap)
	if nearest and frame>=next_prefetch:
		next_prefetch=frame+(XR_PREFETCH_FRAMES if xr_streaming else 1)
		mount_room(town,nearest)
		_lights(nearest,false,best)
	if reading:
		read_time-=town.get_physics_process_delta_time()
		if read_time<=0 or inside!=reading:
			town.captions.clear("resident")
			reading=0
	var upstairs=false
	if inn_upper:
		var q=inn_upper.to_local(at)
		upstairs=q.y>.25 and q.y<5.95 and q.x> -4.5 and q.x<1.5 and q.z>0. and q.z<9.
		upstairs=upstairs or (q.x>=1.5 and q.x<4.5 and q.z>0. and q.z<5.84 and q.y>-.2 and q.y<2.48)
	town.player.in_dwelling=inside!=0 or upstairs or town.in_guest_room()
	rain.target_rain=town.sky.effective_rain
	rain.covered=town.player.in_dwelling or town.regions.inn.contains(at) or town.regions.shop.contains(at) or town.regions.hall.contains(at)
	if rain.target_rain>0 or rain.intensity>0:rain.advance(town.get_physics_process_delta_time())

func offer(town,choice,button):
	for h in near_homes:
		if hall and h.lot!=SHOP:continue
		var p:Vector3=h.to_local(town.player.global_position)
		var prefix:="home/%d/"%h.lot
		if h.at_door(p) and not h.is_physics_processing() and not (town.residents and town.residents.door_busy(h.lot)):
			var clear:bool=not h.obstructed(p,town.player.capsule.radius)
			var text: String="关门" if h.opened else "推门"
			if hall:text="开门回街"
			if not clear:text="退开门扇再操作"
			if not h.content:text="屋内尚未就绪"
			choice.offer(prefix+"door",button+text,2,Vector2(p.x-h.entry,p.z).length())
		if not h.content or not h.contains(p) or p.y>.85:continue
		var at_window:bool=h.sash!=null and p.x < -h.width*.5+1.37 and absf(p.z-h.depth*.5)<.67
		if at_window:
			choice.offer(prefix+"window",button+("合窗" if h.vented else "支起窗扇"),3)
		var lamp_dist:=Vector2(p.x-h.content.desk.x,p.z-h.content.desk.z).length()
		# A pulled-up table shares the window aisle. Leave the sash selectable at its centre.
		var prefer_window:bool=at_window and p.z<=h.depth*.5+.025 and h.content.desk.z<h.depth-.72
		if not prefer_window and lamp_dist<1.15 and p.z>h.content.desk.z-1.03:
			choice.offer(prefix+"lamp",button+("熄灯" if h.content.flame.visible else "点灯"),4,lamp_dist)
		if not h.content.resident.is_empty() and p.z>h.content.trace.z-.87:
			var distance:=Vector2(p.x-h.content.trace.x,p.z-h.content.trace.z).length()
			if distance<1.16:
				var seen=int(town.state.run.get("houses",{}).get(h.lot,{}).get("seen",0))
				var action="再看" if seen & (2 if town.clock.is_night() else 1) else "察看"
				choice.offer(prefix+"trace",button+action+h.content.resident[1],5,distance)
		if h.lot==SHOP and not hall and p.z>h.depth-1.4 and p.x>=.7 and h.content.slip.visible:
			choice.offer(prefix+"paper",button+"取下九灯纸 · 日间可叩后壁",5)
		if h.lot==SHOP and not hall and p.z>h.depth-1.4 and absf(p.x)<.7:
			var label:="查看后壁 · 暮鼓后再来"
			if town.clock.is_night() or town.cycle>0 or recorded(town):
				label="叩响后壁" if not h.opened else "先合上临街的门"
			choice.offer(prefix+"screen",button+label,5)

func use(town,id:String)->bool:
	var h=homes[int(id.get_slice("/",1))]
	if not h.content:return false
	var p:Vector3=h.to_local(town.player.global_position)
	var seen:int=town.state.run.get("houses",{}).get(h.lot,{}).get("seen",0)
	var action=id.get_slice("/",2)
	if town.horror_audio and action!="door":town.horror_audio.events.interact(h,action)
	var story_id:=""
	match action:
		"trace":
			var night=town.clock.is_night()
			story_id=RECORDS.entry(h.lot,seen,night)
			seen|=2 if night else 1
			reading=h.lot
			read_time=6.
			var text:String=h.content.resident[3 if night else 2]
			var note:String=town.passage.recollection(town,h.lot)
			if not note.is_empty():
				text+="\n"+note
				town.score.once("loop_home" if town.cycle>2 else "loop_door")
			town.captions.show("resident",text,12)
		"door":
			if town.residents and town.residents.door_busy(h.lot):return false
			if h.obstructed(p,town.player.capsule.radius):return false
			if town.horror_audio:town.horror_audio.events.interact(h,action)
			if hall:
				leave(town)
				town.score.cue("nine_leave")
			h.set_open(not h.opened)
			if h.opened and h.lot!=SHOP:town.state.run.last_door=h.lot
		"window":h.set_window(not h.vented)
		"lamp":
			h.content.illuminate(not h.content.flame.visible)
		"paper":h.content.slip.hide()
		"screen":
			if hall or h.opened or not resources.has(HALL):return false
			if not town.clock.is_night() and town.cycle==0 and not recorded(town):return false
			hall=resources[HALL].instantiate()
			h.add_child(hall)
			hall.position.z=h.depth
			hall.build(not town.clock.is_night())
			shift(town,OFFSET)
			h.content.reveal(true)
			town.score.cue("nine_again" if town.cycle>0 else ("nine_night" if town.clock.is_night() else "nine_day"))
		_:return false
	if not town.state.run.has("houses"):town.state.run.houses={}
	# An NPC borrowing the door must not record an open door in the player's save.
	var remember_open: bool = town.residents.saved_open(h) if town.residents else h.opened
	town.state.run.houses[h.lot]={"opened":remember_open,"vented":h.vented,"dark":not h.content.flame.visible}
	if h.lot==SHOP and not h.content.slip.visible:town.state.run.houses[h.lot].paper=true
	if seen:town.state.run.houses[h.lot].seen=seen
	if action=="trace":
		if story_id.is_empty():
			trace_checked.emit(h.lot,RECORDS.asset_id(h.content.resident[0]),town.clock.is_night())
		else:
			story_entered.emit(story_id,h.lot,RECORDS.asset_id(h.content.resident[0]),town.clock.is_night())
		return true
	voice.global_position=town.player.global_position+Vector3.UP
	voice.play()
	return true

# Move the same enclosed anteroom, player and top-level camera as one frame.
# Translation is vertical, so heading, movement and animation remain unchanged.
func shift(town,offset:Vector3):
	_anchor=Vector3.INF
	homes[SHOP].global_position+=offset
	town.player.global_position+=offset
	if not town.player.xr:town.player.camera.global_position+=offset
	town.player.reset_physics_interpolation()
	town.player.camera.reset_physics_interpolation()

func leave(town):
	if not hall:return
	var h=homes[SHOP]
	h.content.reveal(false)
	h.rear.disabled=false
	hall.queue_free()
	hall=null
	shift(town,-OFFSET)

func valid(data)->bool:
	if not data is Dictionary:return false
	for id in data:
		if not id is int or not homes.has(id):return false
		var row=data[id]
		if not row is Dictionary or row.size()!=3+int(row.has("paper"))+int(row.has("seen")) or not row.get("vented") is bool or (id==SHOP and row.vented) or not row.get("opened") is bool or not row.get("dark") is bool:return false
		if row.has("seen") and (id==SHOP or not row.seen is int or row.seen<1 or row.seen>3):return false
		if row.has("paper") and (id!=SHOP or not row.paper is bool):return false
	return true

func restore(town):
	if town.horror_audio:town.horror_audio.events.reset()
	if town.residents:town.residents.reset_day()
	departures.restore(town)
	town.episodes.clear()
	reading=0
	town.captions.clear("resident")
	leave(town)
	inside=0
	town.player.in_dwelling=false
	var data=town.state.run.get("houses",{})
	for h in homes.values():
		var row=data.get(h.lot,{})
		h.set_open(row.get("opened",town.passage.open_door(town,h.lot)),true)
		town.passage.dress(town,h)
		h.set_window(row.get("vented",false),true)
		if h.content:h.content.illuminate(not row.get("dark",false))
		if h.content and h.content.slip:h.content.slip.visible=not recorded(town)
