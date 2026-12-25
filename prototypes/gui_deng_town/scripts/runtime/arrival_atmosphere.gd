extends RefCounted
## Main-town atmosphere only. No progress flags or independent timers.
var birds
var leaves
var bird_day:float
var leaf_day:float
var bird_night:float
var leaf_night:float
var glow:=OmniLight3D.new()
var tea:=preload("res://scripts/inn_tea.gd").new()
const Batch=preload("res://scripts/world/landscape_builder.gd")
var blind:=Batch.new()
var lining:=StandardMaterial3D.new()

func bind(town):
	var mixer=town.soundscape.mixer
	birds=mixer.get_node("Wildlife")
	leaves=mixer.get_node("Leaves")
	bird_day=birds.day_db
	leaf_day=leaves.day_db
	bird_night=birds.night_db
	leaf_night=leaves.night_db
	for id in [3,4,5]:
		fit_window(town.town.get_node("Architecture/wall_window%d"%id),id==5)
	dress_stall(town.walk)
	serve(town.town.get_node("Props/table"))

func pace(town)->float:
	# A short, finite twilight on the approach. Browsing cannot stall night.
	var pos=town.player.global_position
	if town.arrived and town.clock.hour>=17.5 and town.clock.hour<18. and not town.found.has("ledger"):
		if absf(pos.x)<10. and pos.z>=-12. and pos.z<=19.:
			return .15
	return 1.

func advance(town):
	var pos=town.player.global_position
	var road=1.-smoothstep(8.,18.,absf(pos.x))
	var hush=road*smoothstep(1.,23.,pos.z)*(1.-smoothstep(37.,86.,pos.z))
	birds.day_db=bird_day-16.*hush
	leaves.day_db=leaf_day-6.*hush
	evening(town,road,pos.z)
	tea.steam.visible=not town.clock.is_night() and not town.exploration.rite.released()
	var wind:float=town.ambience_driver.elapsed
	var gust=pow(maxf(0.,sin(wind*1.36+.7)),4.)
	blind.rotation.x=-.05-.025*sin(wind*2.)-.12*gust

func part(parent:Node3D,at:Vector3,size:Vector3,tint:String)->MeshInstance3D:
	var piece=MeshInstance3D.new()
	var box=BoxMesh.new()
	box.size=size
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(tint)
	box.material=mat
	piece.mesh=box
	parent.add_child(piece)
	piece.position=at
	return piece

func dress_stall(walk):
	# Follow the market crossbeam. The whole drop stays over the counter.
	blind.name="SplitBlind"
	walk.add_child(blind)
	blind.position=Vector3(.5,3.29,12.22)
	for i in 6:
		var x=(i-2.5)*.51
		var h=[1.17,1.08,.64,.72,1.12,1.28][i]
		var angle=.08 if i%2 else -.08
		blind.block(Vector3(x,-h*.5,0),Vector3(.5,h,.038),"354341" if i%2 else "424f4a",angle)
		for y in [.06,.105]:
			blind.block(Vector3(x,y-h,.022),Vector3(.5,.019,.009),"ab926f",angle)
		blind.block(Vector3(x,-h,0),Vector3(.51,.032,.05),"654834",angle)
	blind.finish()
	# A recessed slit between the bamboo uprights.
	lining.albedo_color=Color("a68352")
	lining.emission_enabled=true
	lining.emission_energy_multiplier=.36
	lining.emission=Color("ed9955")
	var paper=part(walk,Vector3(.5,2.28,11.03),Vector3(2.69,1.,.05),"806849")
	paper.material_override=lining
	var screen=Batch.new()
	walk.add_child(screen)
	for i in 15:
		screen.block(Vector3(.5+(i-7)*.18,2.28,11.08),Vector3(.087,1.,.05),"412a1c")

	screen.finish()

func listen(town,audio):
	if town.clock.is_night() or audio.listener.z<14.:return
	if audio.offer(town,"market_blind","bamboo",blind.global_position,8.5,"",0.,-12.):
		# Brief accent leaves space for the tree and ledger on a running approach.
		audio.wait=1.8

func serve(table:Node3D):
	# Keep everything in table space so an edited prop carries its place setting.
	var top:float=table.get_node("Visual").get_aabb().end.y
	var tray=part(table,Vector3(.435,top+.014,0),Vector3(.62,.028,.36),"452518")
	tray.name="SinglePlace"
	tray.rotation.y=PI*.5
	for side in [-1.,1.]:
		part(tray,Vector3(side*.30,.032,0),Vector3(.018,.052,.36),"714225")
		part(tray,Vector3(0,.032,side*.17),Vector3(.60,.052,.018),"714225")
	tray.add_child(tea)
	tea.position=Vector3(.038,.014,-.038)
	var cloth=part(table,Vector3(-.415,top+.041,-.03),Vector3(.27,.08,.48),"737866")
	for z in [-.19,-.165,.165,.19]:
		part(cloth,Vector3(0,.041,z),Vector3(.27,.004,.012),"c4b188")
	part(tray,Vector3(.16,.031,.113),Vector3(.046,.034,.076),"828e78")
	for z in [.095,.133]:
		part(tray,Vector3(.06,.056,z),Vector3(.39,.015,.015),"bb884a")

func fit_window(frame:Node3D,lit:bool):
	var bars=Batch.new()
	frame.add_child(bars)
	# Inner muntins on the blank back of the paper, aligned to the outer lattice.
	for i in range(-3,4):
		bars.block(Vector3(1.5+.16125*i,1.615,-.072),Vector3(.029,1.16,.045),"422c20")
	for y in [1.21,1.63,2.02]:
		bars.block(Vector3(1.5,y,-.081),Vector3(1.32,.033,.048),"452d21")
	bars.finish()
	if not lit:return
	frame.add_child(glow)
	glow.position=Vector3(1.5,1.66,-.52)
	glow.light_color=Color("ffd59a")
	glow.omni_range=3.8
	glow.light_specular=.25

func evening(town,road:float,z:float):
	var hour:float=town.clock.hour
	var warm=smoothstep(5.98,6.3,hour)*(1.-smoothstep(17.7,18.12,hour))
	var before=smoothstep(17.72,17.99,hour)*(1.-smoothstep(18.,18.32,hour))
	var street=road*smoothstep(-17.,-9.,z)*(1.-smoothstep(19.,28.,z))
	birds.day_db-=street*before*12.
	leaves.day_db-=street*before*6.
	birds.night_db=bird_night-street*(6.+10.*before)
	leaves.night_db=leaf_night-street*(2.+5.*before)
	glow.light_energy=warm*.92*clampf(town.desk_light.light_energy/1.1,0.,1.)
	glow.visible=warm>.001
	lining.emission_energy_multiplier=.36*warm
