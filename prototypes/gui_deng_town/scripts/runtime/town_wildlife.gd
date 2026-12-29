extends Node3D
const Habitat=preload("res://addons/ambient_wildlife/habitat.gd")
var events=preload("wildlife_events.gd").new()
var habitats:Array=[]
var town
var cat
var reset_pending:=true
var enabled:=true
var generation:=-1
var water_wait:=0.

# Metres at rest (including tails). Keep a common scale across habitats and poses.
const SCALE={
	"crow":.72, "sparrow":.69, "rat":.54, "cat":.94,
	"moth":.29, "firefly":.18, "dragonfly":.43, "spider":.32,
	"frog":.34, "fish":.72, "bat":.54, "snake":.95,
}

func habitat(kind:String,p:Vector3,n:int,r:float,route:=Vector3.FORWARD*2.):
	var h=Habitat.new()
	h.species=kind
	h.name=kind.capitalize()+str(habitats.size())
	h.seed_value=159+habitats.size()*431
	h.automatic=false
	h.cautious=true
	h.alert_radius=Habitat.INSTINCTS[kind][0]
	h.hour=town.clock.hour
	h.position=to_local(p)
	h.count=n
	h.radius=r
	h.route=route
	h.size_factor=SCALE[kind]
	add_child(h)
	h.set_physics_process(false)
	habitats.append(h)
	return h

func bind(host):
	town=host
	events.bind(town)
	var valley=town.get_node("Valley")
	habitat("crow",valley.point(25.,-.43,.05),4,.94,Vector3(2.6,0,-.58))
	habitat("sparrow",valley.point(42.,.15,.05),8,1.06,Vector3(-2.75,0,-.61))
	habitat("crow",Vector3(1.36,.04,-30.5),3,.72,Vector3(1.9,0,-1.9))
	habitat("rat",Vector3(1.31,.02,-9.68),3,.76,Vector3(-.82,0,-1.35))
	for lamp in town.walk.embers:
		var group=habitat("moth",lamp.global_position,7,.82,Vector3.ZERO)
		group.set_meta("lamp",lamp)
	habitat("firefly",town.walk.to_global(town.walk.TREE_BASE)+Vector3(1.49,.62,.11),30,1.94)
	habitat("firefly",Vector3(48.,10.2,-34.),26,2.8)
	habitat("fish",Vector3(6.,-.922,-18.9),8,.83,Vector3(.1,0,1.6))
	habitat("dragonfly",Vector3(4.6,-.21,-18.4),4,.66)
	habitat("frog",Vector3(4.56,-.895,-17.6),3,.13,Vector3(.88,-.155,0))
	habitat("bat",Vector3(8.,6.4,-22.4),6,2.1)
	habitat("bat",Vector3(133.,38.7,-22.),5,1.53)
	habitat("spider",Vector3(.42,2.86,-6.6),1,0.,Vector3.ZERO)
	habitat("snake",valley.point(50.,-.86,.08),1,0.,Vector3(-1.76,0,-.85))
	cat=habitat("cat",Vector3.ZERO,1,0.,Vector3.FORWARD)
	# Append only. Keep the existing habitat IDs, seeds and director bindings.
	habitat("crow",valley.point(97.,.1,.04),3,.82,Vector3(-.95,0,-3.6))
	habitat("sparrow",valley.point(73.,.48,.04),5,.78,Vector3(-1.05,0,-2.5))
	habitat("sparrow",Vector3(.53,.83,14.05),4,.65,Vector3(-2.71,0,-.6))
	habitat("rat",Vector3(.53,.83,14.05),2,.42,Vector3(-.8,0,-1.61))
	# Keep the shoal outside the quay wall. Frogs leave the exposed
	# north lip of the ferry landing, clear of the mooring post.
	habitat("fish",Vector3(5.55,-.948,-10.1),6,.54,Vector3(.04,0,1.38))
	habitat("frog",Vector3(11.85,.03,-32.05),3,.24,Vector3(-.11,-1.08,-.97))
	habitat("dragonfly",Vector3(11.8,.32,-32.56),4,.42)
	habitat("firefly",Vector3(4.58,1.18,-11.),20,.78)
	habitat("bat",Vector3(6.85,3.86,-10.8),4,1.14)
	# East landing, behind the bridge. Tie silk to the actual crossbeam.
	var pier=town.get_node("Town/Terraces/FerryWaitingShelter")
	habitat("spider",pier.to_global(Vector3(-.73,2.19,1.74)),1,0.,Vector3.ZERO)
	habitat("firefly",Vector3(13.6,.64,-33.5),18,1.36)
	habitat("fish",Vector3(11.67,-.927,-33.52),6,.4,Vector3(1.34,0,.11))
	habitat("snake",valley.point(62.,.52,.04),1,0.,Vector3(1.68,0,-.95))
	# Leave quiet stretches between the lit bend, damp verge and bridge.
	habitat("bat",valley.point(84.,.24,3.36),3,.73)
	habitat("firefly",valley.point(67.,1.87,.89),12,1.03)
	habitat("rat",valley.point(52.,-.71,.09),2,.34,Vector3(-1.62,0,-.86))
	for h in habitats:
		if h.species=="snake":h.alert_radius=3.15
		if h.species=="rat":h.alert_radius=2.85
		if h.species=="frog":h.alert_radius=2.65
		h.root.hide()

func ground(p:Vector3)->Vector3:
	var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.54,p-Vector3.UP*1.25,1,[town.player.get_rid()])
	var hit=get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and hit.normal.y>.7:p.y=hit.position.y+.009
	return p

func reset():
	events.reset()
	reset_pending=true

func refresh():
	water_wait=0.
	events.reset()
	var plan=events.cat_plan(town)
	cat.global_position=ground(plan.at)
	cat.route=ground(cat.global_position+plan.route)-cat.global_position
	cat.behavior=plan.mode
	for h in habitats:
		h.respond("")
		h.reset_activity()
		h.speaker.stop()
		if h==cat:
			h.rebuild()
		if generation<0 and h.species=="frog" and h.global_position.y>-.1:
			h.global_position=ground(h.global_position)
			h.route.y=-1.05-h.global_position.y
			# Stagger the three frogs on the last plank, clear of the mooring post.
			h.homes.assign([Vector3(-.54,0,.066),Vector3(-.13,0,-.055),Vector3(.53,0,.115)])
		if generation<0 and h.species in ["rat","crow","sparrow","snake"]:
			var pos=h.global_position
			h.global_position=ground(pos)
			h.route=ground(pos+h.route)-h.global_position
			for i in h.homes.size():
				h.homes[i]=h.to_local(ground(h.to_global(h.homes[i])))
		h.motion.reset(h)
	generation=town.cycle
	reset_pending=false

func hear_bell():
	if not enabled or town.dwellings.inside!=0 or town.in_guest_room():return
	var p:Vector3=town.player.global_position
	for h in habitats:
		if not h.root.is_visible_in_tree() or not h.cautious_now():continue
		if h.species in ["moth","firefly","spider","fish"]:continue
		if p.distance_to(h.global_position)>8.:continue
		var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.2,h.global_position+Vector3.UP*.22,1)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			h.startle()

func advance(dt:float):
	if not enabled:
		if visible:
			hide()
			events.clear()
			for h in habitats:h.speaker.stop()
		return
	show()
	if reset_pending or generation!=town.cycle:refresh()
	var p:Vector3=town.player.global_position
	var blocked:bool=not town.soundscape.mixer.events_enabled or town.dwellings.inside!=0 or not town.allow_anomalies()
	for h in habitats:
		h.hour=town.clock.hour
		h.rain=town.sky.effective_rain
		if h.has_meta("lamp"):
			var lamp=h.get_meta("lamp")
			h.global_position=lamp.global_position
			h.lit=lamp.visible and lamp.light_energy>.16
	events.advance(dt,town.clock.is_night(),town.clock.hour,blocked,p,habitats)
	water_wait=maxf(0.,water_wait-dt)
	for h in habitats:
		h.quiet=blocked or events.active!="" or (town.horror_audio!=null and town.horror_audio.sound.hush>.35)
		var previous=h.activity
		var depth:float=h.motion.centers[0].y
		h.advance(dt,p)
		if h.activity!=Habitat.Activity.FLEE:continue
		if previous!=h.activity:
			match h.species:
				"rat":h.call_at("",h.motion.centers[0],preload("res://assets/foley/wildlife/scurry.wav"),1.16,-12.)
				"snake":h.call_at("",h.motion.centers[0],preload("res://assets/foley/wildlife/grass.wav"),.90,-13.)
		if h.species in ["frog","fish"]:
			var at:Vector3=h.motion.centers[0]
			# One disturbance as the lead frog actually reaches the river or a fish dives.
			var depth_limit:float=h.route.y+.045 if h.species=="frog" else -.055
			if depth>depth_limit and at.y<=depth_limit:
				water_contact(h,at)

func water_contact(h,at:Vector3):
	# The river has one impact slot. Preserve the frog splash when the shoal follows.
	if h.species=="fish" and water_wait>0.:return
	var river=town.get_node("Valley").main_river
	if not river:return
	water_wait=1.4
	river.ripple(h.to_global(at))
	h.call_at("",at,preload("res://assets/foley/wildlife/bank.wav"),1.07 if h.species=="frog" else .84,-13.)
