extends RefCounted
## Optional events. Only the physical closing of an opened window persists.
const Timber=preload("res://scenes/parts/joinery/timber.gd")
const MEALS=[11,13,19,26,33,40]
var visited:={}
var observed:={}
var spent:={}
var marked:={}
var cooldown:=0.
var outside:=0.
var scan:=0.
var door_lot:=0
var shadow
var voice:AudioStreamPlayer3D
var age:=0.
var glimpse:=0.
var last:=""
var active:=""

func reset():
	stop()
	visited.clear()
	observed.clear()
	spent.clear()
	marked.clear()
	cooldown=0.
	outside=0.
	scan=0.
	last=""

func stop():
	if is_instance_valid(shadow):
		shadow.hide()
		shadow.queue_free()
		shadow=null
	if voice:voice.stop()
	active=""
	door_lot=0

func start(id:String,h):
	last=id
	active=id
	door_lot=h.lot
	spent[id]=true
	cooldown=38.
	age=0.
	glimpse=0.

func sound(town,point:Vector3,stream:AudioStream,level:float):
	if not voice:voice=town.AUDIO.emitter(town.soundscape,"EmptyRoom",Vector3.ZERO,15.,4.)
	voice.global_position=point
	voice.stream=stream
	voice.volume_db=level
	voice.play()

func in_view(town,point:Vector3)->bool:
	var cam:Camera3D=town.player.camera
	if not cam.is_position_in_frustum(point):return false
	var ray=PhysicsRayQueryParameters3D.create(cam.global_position,point,1,[town.player.get_rid()])
	return cam.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func show_shadow(town,h):
	start("shadow",h)
	shadow=make_shadow(town,h,Vector3(h.entry+.31,.19,.72))
	sound(town,shadow.global_position+Vector3.UP,town.AUDIO.CREAK,-11.)

static func make_shadow(town,h,at:Vector3):
	var shadow=preload("res://scripts/apparition.gd").new()
	shadow.name="AtThreshold"
	shadow.position=at
	shadow.rotation.y=PI+.28
	shadow.tint=Color("685e59")
	shadow.glow=.19
	var figure=Node3D.new()
	figure.name="Figure"
	shadow.add_child(figure)
	var visual=preload("res://addons/character_system/visual.gd").new()
	visual.name="Model"
	visual.profile=town.actors.actor("PaperArtisan").visual.profile
	figure.add_child(visual)
	h.add_child(shadow)
	shadow.apply_visibility(true)
	visual.play_action("idle",0.,1.,true)
	return shadow

func scroll(h)->Vector3:
	return Vector3(h.content.scroll_x,1.86,h.depth-.282)

func stamp(h):
	if not h.content or h.content.has_node("Cinnabar"):return
	var ink=Timber.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=h.lot
	# Broken pigment along the edges, with a gap at the hollow of the palm.
	for i in range(-10,11):
		var y=i*.007
		var r=.074*sqrt(1.-pow(i/10.5,2.))
		for side in [-1,1]:
			var gap=rng.randf_range(0.,.014) if abs(i)<5 else 0.
			var width=maxf(.004,r-gap-rng.randf_range(0.,.009))
			ink.box(Vector3(side*(gap+width*.5),y,0),Vector3(width,.0072,.003),["672a1d","71271b","852d20"][rng.randi_range(0,2)])
	for i in 4:
		var length:float=[.115,.155,.139,.095][i]
		for j in 3:
			var offset=length*(j+.5)/3.
			var angle=.18-.12*i
			ink.box(Vector3((i-1.45)*.037-sin(angle)*offset,.056+offset,0),Vector3(.027-.003*j,length*.30,.005),"732619",angle)
	ink.box(Vector3(-.087,.032,0),Vector3(.035,.111,.005),"77271d",.63)
	for i in 3:
		ink.box(Vector3(-.05+i*.043,-.104-i*.025,0),Vector3(.005,.13+i*.061,.004),"8a3321")
	var print_mesh=MeshInstance3D.new()
	print_mesh.name="Cinnabar"
	print_mesh.mesh=ink.finish()
	h.content.add_child(print_mesh)
	print_mesh.position=scroll(h)
	print_mesh.rotation.z=-.18

func restore(town):
	for id in marked:
		var room=town.dwellings.homes[id].content
		if room and room.has_node("Cinnabar"):room.get_node("Cinnabar").free()
	reset()

func play_out(town,delta:float):
	var h=town.dwellings.homes[door_lot]
	var gap:float=town.player.global_position.distance_to(h.to_global(Vector3(h.entry,.25,0)))
	age+=delta
	if town.dwellings.inside or gap>12.:
		stop()
		return
	match active:
		"shadow":
			if not h.opened or gap<1.55 or age>5.:
				stop()
				return
			if glimpse>0. or in_view(town,shadow.global_position+Vector3.UP*1.34):
				glimpse+=delta
				shadow.set_manifestation(1.-smoothstep(.23,.56,glimpse))
				if glimpse>=.56:stop()
		"meal":
			if gap<2.4 or h.opened or age>6.:stop()
		"window":
			if age>2.:stop()

func advance(town,delta:float,blocked:bool)->bool:
	cooldown=maxf(0.,cooldown-delta)
	var homes=town.dwellings
	outside=outside+delta if not homes.inside else 0.
	var night:bool=town.clock.is_night()
	if blocked or not night or not town.arrived:
		if active!="":stop()
	if active!="":
		play_out(town,delta)
		return true
	scan-=delta
	if scan>0.:return false
	scan=.15
	var inside:int=homes.inside
	if inside and inside!=homes.SHOP:
		var current=homes.homes[inside]
		visited[inside]=true
		if current.content and not observed.has(inside) and in_view(town,current.to_global(scroll(current))):
			observed[inside]=true
	for h in homes.near_homes:
		if marked.has(h.lot):stamp(h)
	if blocked or inside or not night or not town.arrived or cooldown>0. or town.discovery.wait>0.:return false
	var p:Vector3=town.player.global_position
	for h in homes.near_homes:
		if h.lot==homes.SHOP or not h.content:continue
		var door:Vector3=h.to_global(Vector3(h.entry,.25,0))
		var gap:=p.distance_to(door)
		if gap>10. or absf(p.y-door.y)>2.:continue
		if visited.has(h.lot) and gap>2.7:
			if h.vented and not spent.has("window"):
				start("window",h)
				h.set_window(false)
				var row:Dictionary=town.state.run.get("houses",{}).get(h.lot,{})
				if row.has("vented"):row.vented=false
				sound(town,h.sash.global_position,town.discovery.SOUNDS.shutter,-7.)
				return true
			if not spent.has("shadow") and h.opened and gap<6.8 and h.to_local(p).z<0.:
				var cam:Camera3D=town.player.camera
				if cam.is_position_behind(door+Vector3.UP) and cam.global_position.distance_to(door)>1.:
					show_shadow(town,h)
					return true
			if observed.has(h.lot) and gap>5. and not spent.has("print") and not in_view(town,h.to_global(scroll(h))):
				start("print",h)
				marked[h.lot]=true
				stamp(h)
				stop()
				return true
		if outside>8. and h.lot in MEALS and not visited.has(h.lot) and not h.opened and gap>3.6 and gap<8. and h.to_local(p).z<0. and not spent.has("meal"):
			start("meal",h)
			sound(town,h.to_global(h.content.trace),preload("res://assets/foley/town/supper.wav"),-6.)
			return true
	return false
