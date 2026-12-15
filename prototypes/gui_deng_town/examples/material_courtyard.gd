extends Node3D
const Lib=preload("res://addons/material_library/library.gd")
const TreeModel=preload("res://addons/procedural_trees/tree.gd")
var library
var aged:=false
var dark:=false
var lights:=[]
var zones:Array
var baseline:=false

func _ready():
	zones=[$West,$East]
	if not baseline:library=Lib.new()
	$View.look_at(Vector3(-.10,1.75,1.4))
	var env:=Environment.new()
	$Sky.environment=env
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.fog_enabled=true
	env.fog_density=.009
	$East/Field.set_surface_water(0.)
	for zone in zones:
		# Curves are per path even when the authored starting points coincide.
		zone.get_node("Drive").curve=zone.get_node("Drive").curve.duplicate()
		if not baseline:decorate(zone,false,true)
		for sign_x in [-1.42,1.42]:
			lantern(zone,Vector3(sign_x,2.24,1.04))
	backdrop()
	night(false)

func decorate(zone,old:bool,only_empty:=false):
	var house=zone.get_node("House")
	var roof=house.get_node("Roof")
	var field=zone.get_node("Field")
	var wood:="wood_aged" if old else "wood_rough"
	for row in [[house,"timber",wood,null],[house,"plaster","plaster_damaged" if old else "plaster_lime",field],
			[roof,"tiles","tile_grey",null],[roof,"wood",wood,null],[zone.get_node("Drive"),"stone","stone_paving",field]]:
		if only_empty and row[0].get(row[1]):continue
		library.apply(row[0],row[1],row[2],{},row[3])

func night(on:bool):
	dark=on
	var env=$Sky.environment
	env.background_color=Color("253948") if on else Color("879fa5")
	env.fog_light_color=env.background_color
	env.ambient_light_color=Color("92b8cc") if on else Color("deedff")
	env.ambient_light_energy=.46 if on else .41
	$Sun.light_energy=.36 if on else .58
	$Sun.light_color=Color("99c3f9") if on else Color("ffedd2")
	for lamp in lights:lamp.light_energy=3.2 if on else .58

func solid(parent,mesh,p:Vector3,mat:Material):
	var view:=MeshInstance3D.new()
	view.mesh=mesh
	view.material_override=mat
	view.position=p
	parent.add_child(view)
	return view

func paint(hex:String):
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(hex)
	return mat

func lantern(zone,p:Vector3):
	var frame=paint("43291a")
	var paper=paint("b54418")
	paper.emission_enabled=true
	paper.emission=Color("ff8532")
	paper.emission_energy_multiplier=1.35
	for i in 5:
		var ring:=CylinderMesh.new()
		ring.radial_segments=8
		ring.top_radius=[.025,.135,.17,.135,.014][i]
		ring.bottom_radius=ring.top_radius
		ring.height=[.43,.065,.39,.07,.24][i]
		solid(zone,ring,p+Vector3.UP*[.42,.21,0.,-.21,-.35][i],paper if i==2 else frame)
	var glow:=OmniLight3D.new()
	glow.light_color=Color("ff9d49")
	glow.omni_range=4.4
	glow.position=p+Vector3.FORWARD*.28
	zone.add_child(glow)
	lights.append(glow)

func backdrop():
	var ground:=BoxMesh.new()
	ground.size=Vector3(110,.15,110)
	solid(self,ground,Vector3.DOWN*.2,paint("555544"))
	var rng:=RandomNumberGenerator.new()
	rng.seed=391
	for i in 17:
		var peak:=SphereMesh.new()
		peak.radial_segments=8
		peak.rings=4
		peak.height=1.
		var view=solid(self,peak,Vector3(i*5-41,-2,-18-rng.randf()*20),paint("293e41"))
		view.scale=Vector3(16,12+rng.randf()*10,18)
	for i in 15:
		var tree=TreeModel.new()
		tree.position=Vector3(-17+i*2.5,0,-6-rng.randf()*3)
		if i in [0,14]:tree.position=Vector3([-10.,10.][[0,14].find(i)],0,2)
		tree.tree_seed=62+i
		tree.distant=i%3!=0
		add_child(tree)
	for side in [-1,1]:
		for row in 2:
			var wall:=BoxMesh.new()
			wall.size=Vector3(.52,1.35 if not row else .15,16)
			solid(self,wall,Vector3(side*10.2,1.39 if row else .61,1),paint("404347" if row else "82796b"))

func _unhandled_key_input(event):
	if not event.pressed or event.echo:return
	match event.keycode:
		KEY_N:night(not dark)
		KEY_R:$West/Weather.target_rain=1.-$West/Weather.target_rain
		KEY_A:
			aged=not aged
			decorate($West,aged)
		KEY_M:$West/Field.view=($West/Field.view+1)%6
