extends RefCounted
## Game-side adapter. Only the route cursor belongs to a save.
signal advanced(id:String, count:int, finished:bool)
const Book=preload("res://story/episodes.gd")
const Ledger=preload("res://story/episodes.tres")
var routes={}
var signatures={}
var town
var active_lot:=0
var remaining:=0.
var elapsed:=0.
var light:OmniLight3D
var ghost:Node3D
var ending:=""
var effect:=0
var dark:=false

func bind(game):
	town=game
	town.dwellings.story_entered.connect(on_entry)
	town.dwellings.trace_checked.connect(on_check)
	var enabled=[]
	var library:Resource=Ledger
	for row in library.stories:
		if row is Dictionary and row.get("enabled",false):enabled.append(row)
	var issue=configure(enabled)
	if issue:push_warning("单元故事未加载  "+issue)

func configure(list:Array)->String:
	var issue=Book.validate(list,town.dwellings.RECORDS)
	if issue:return issue
	clear()
	routes.clear()
	signatures.clear()
	for item in list:
		if item.enabled:
			routes[item.id]=item.duplicate(true)
			signatures[item.id]=Book.signature(item)
	return ""

static func valid(data)->bool:
	if not data is Dictionary:return false
	for id in data:
		var row=data[id]
		if not id is String or not row is Dictionary or row.size()!=2:return false
		if not row.get("count") is int or row.count<1 or not row.get("signature") is String or row.signature.length()!=64:return false
	return true

func progress(id:String)->int:
	if not routes.has(id):return 0
	var record=town.state.run.get("episodes",{}).get(id,{})
	if record.get("signature","")!=signatures[id]:return 0
	return record.count if record.count<=routes[id].steps.size() else 0

func on_entry(id:String,lot:int,asset:String,night:bool):
	if routes.has(id):investigate(routes[id],lot,asset,night)

func on_check(lot:int,asset:String,night:bool):
	for item in routes.values():
		if investigate(item,lot,asset,night):break

func investigate(item,lot:int,asset:String,night:bool)->bool:
	var count=progress(item.id)
	# A revisit can recover missed text without replaying the manifestation or events.
	var phase=2 if night else 1
	var s=item.steps[count] if count<item.steps.size() else null
	if not s or s.lot!=lot or s.asset!=asset or (s.phase and s.phase!=phase):
		if active_lot==lot and dark==night:return false
		for i in range(count-1,-1,-1):
			var prior=item.steps[i]
			if prior.lot==lot and prior.asset==asset and prior.phase in [0,phase]:
				town.captions.show("resident",item.ending if i==item.steps.size()-1 else prior.text,12)
				return true
		return false
	var room=town.dwellings.homes[lot].content
	if not room or town.dwellings.inside!=lot:return false
	if not town.state.run.has("episodes"):town.state.run.episodes={}
	count+=1
	town.state.run.episodes[item.id]={"count":count,"signature":signatures[item.id]}
	var done=count==item.steps.size()
	present(s,room,night,item.ending if done else "")
	advanced.emit(item.id,count,done)
	return true

func present(s,room,night:bool,last:String):
	clear()
	elapsed=0.
	active_lot=s.lot
	effect=s.effect
	dark=night
	ending=last
	remaining=12. if ending else 6.
	town.captions.show("episode",s.text,14)
	if effect:
		light=OmniLight3D.new()
		light.light_color=[Color.WHITE,Color("ffba68"),Color("73d5d6"),Color("ff6147")][effect]
		light.omni_range=2.6
		light.position=room.trace+Vector3(-.52,1.35,-.65)
		room.add_child(light)
	if night and s.ghost:
		var source=town.actors.actor(s.ghost)
		if not source or not source.visual:return
		ghost=preload("res://scripts/apparition.gd").new()
		ghost.name="EpisodeEcho"
		ghost.set_meta("story_dynamic",true)
		ghost.signature_sound=source.signature_sound
		ghost.tint=source.tint
		ghost.position=Vector3(room.trace.x-.8,.19,room.trace.z+.26)
		var figure=Node3D.new()
		figure.name="Figure"
		ghost.add_child(figure)
		var model=preload("res://addons/character_system/visual.gd").new()
		model.name="Model"
		model.profile=source.visual.profile
		figure.add_child(model)
		room.add_child(ghost)
		var target=town.player.global_position
		target.y=ghost.global_position.y
		if ghost.global_position.distance_squared_to(target)>.001:
			ghost.look_at(target,Vector3.UP,true)
		ghost.apply_visibility(true)
		ghost.set_manifestation(0.)
		ghost.play_arrival()

func advance(delta:float):
	if not active_lot:return
	elapsed+=delta
	remaining-=delta
	if remaining<=0 or town.dwellings.inside!=active_lot or town.clock.is_night()!=dark:
		clear()
		return
	if ending and remaining<=6.:
		town.captions.show("episode",ending,14)
		ending=""
	if is_instance_valid(light):
		light.light_energy=.78+.38*sin(remaining*13.) if effect==1 else .96
	if is_instance_valid(ghost):
		ghost.set_manifestation(smoothstep(0.,.9,elapsed)*smoothstep(0.,1.2,remaining))

func clear():
	if active_lot:town.captions.clear("episode")
	for node in [light,ghost]:
		if is_instance_valid(node):
			node.hide()
			node.queue_free()
	light=null
	ghost=null
	active_lot=0
	remaining=0.
	ending=""
