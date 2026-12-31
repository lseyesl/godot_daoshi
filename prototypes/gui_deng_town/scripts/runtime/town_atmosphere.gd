extends RefCounted
## Per-world bindings only. Story lights, time and the global environment belong to their hosts.
const Bank=preload("res://addons/local_fog/bank.gd")
var banks: Array[Bank]=[]
var fixtures: Array[OmniLight3D]=[]
var papers={}
var window_light:MultiMeshInstance3D
var powers: Array[float]=[]
var mineral: Array[ShaderMaterial]=[]
var temple: Dictionary={}
var dock_wood:ShaderMaterial
var bridge:StandardMaterial3D
var elapsed:=0.
var waterways:Array=[]
var water:=0.
var last_state:=Vector3(-1,-1,-1)
var intensity:=1.
var enabled:=true:
	set(value):
		enabled=value
		last_state=Vector3(-1,-1,-1)

## Host palette only. The sky still owns the clock, clouds, weather and lightning.
func setup_sky(sky):
	sky.day_sky=Color("859091")
	sky.night_sky=Color("0c1625")
	sky.day_fog=Color("7b8382")
	sky.night_fog=Color("121e2c")
	sky.day_ambient=Color("a1abae")
	sky.night_ambient=Color("73889f")
	sky.sun_energy=.265
	sky.moon_energy=.119
	sky.cloud_color=Color("a5afae")
	sky.softness=.26
	sky.density=1.08

func relight(host,day:float,highland:float,valley:float,ridge:float):
	var sky=host.sky
	# Only the base cover varies here. Sky applies actual rain and the phase of the moon.
	sky.coverage=lerpf(.48,.84,day)
	sky.apply_at(host.clock.hour,highland,valley,ridge)
	var env:Environment=sky.atmosphere
	var key:DirectionalLight3D=sky.key
	# Stronger eave shadows and less extra haze above the valley in daylight.
	var plateau:=highland*ridge
	key.shadow_opacity=lerpf(.72,.22+.25*plateau,day)
	key.light_specular=lerpf(.55,.21,day)
	# The plugin resets these every call. Leave additive lightning and dusk hues intact.
	key.light_color=key.light_color.lerp(Color("c7d1d4"),day*.83)
	env.ambient_light_energy-=lerpf(.035,.025,day)*(1.-.18*sky.effective_rain)
	env.fog_density+=lerpf(.003,.008-.007*plateau,day)
	env.fog_light_color=env.fog_light_color.darkened(.33*highland*(1.-day))

func bank(parent:Node3D,title:String,p:Vector3,size:Vector3,density:float,color:String,wind:Vector2):
	var mist=Bank.new()
	mist.name=title
	mist.clear_radius=2.75
	mist.position=p
	mist.size=size
	mist.density=density
	mist.night_color=Color(color).darkened(.31)
	mist.day_color=Color("969f9f")
	mist.day_amount=.50
	mist.wind=wind
	mist.noise_seed=348+27*banks.size()
	mist.scale_m=clampf(size.x*.27,2.,9.)
	mist.fade_distance=86. if size.y>4. else 48.
	parent.add_child(mist)
	banks.append(mist)

func bind(host,quarter,porch):
	var group=Node3D.new()
	group.name="LocalMist"
	host.add_child(group)
	bank(group,"Pass",Vector3(1,.64,22),Vector3(24,2.25,12),.039,"607588",Vector2(.39,.09))
	bank(group,"Lane",Vector3(-1,1.36,10),Vector3(7,1.4,14),.069,"526478",Vector2(.11,.05))
	bank(group,"Canal",Vector3(6,.76,-24),Vector3(8,2.4,16),.062,"577c84",Vector2(.08,-.24))
	bank(group,"Bamboo",Vector3(54,12.84,-46),Vector3(22,3.7,13),.067,"537d77",Vector2(.26,-.11))
	bank(group,"Ravine",Vector3(72,14,-55),Vector3(39,7.2,17),.039,"577181",Vector2(.43,.13))
	bank(group,"HighCloud",Vector3(89,24,-62),Vector3(52,6.7,14),.046,"657f91",Vector2(.61,.04))
	bank(group,"Graves",Vector3(74.2,20.23,-23.75),Vector3(12,1.63,10),.071,"576c82",Vector2(-.13,.04))
	bank(group,"Steps",Vector3(97,31.63,-27),Vector3(9,2.6,13),.064,"5e738b",Vector2(.06,-.29))
	bank(group,"Court",Vector3(122,32.56,-28),Vector3(19,1.3,17),.06,"647883",Vector2(-.14,.06))
	bank(group,"Lake",Vector3(-6.,.03,-79.),Vector3(51,3.2,32),.042,"687d88",Vector2(-.24,.06))
	for lamp in host.walk.embers: register_flame(lamp)
	for mat in host.weather.materials.values(): mat.set_shader_parameter("overcast_finish",true)
	papers=quarter.paper_glows
	window_light=quarter.paper_light
	for parent in [quarter,host.get_node("Valley")]:
		for child in parent.get_children():
			if child is OmniLight3D and child.has_meta("ambient_flame"):
				register_flame(child)
				fixtures.append(child)
				powers.append(child.light_energy)
	var dock=host.get_node("Valley/NorthLake")
	dock_wood=dock.plank.material
	register_flame(dock.lamp)
	fixtures.append(dock.lamp)
	powers.append(dock.lamp.light_energy)
	fixtures.append(porch)
	powers.append(porch.light_energy)
	porch.shadow_enabled=host.porch_shadows
	porch.shadow_bias=.08
	porch.distance_fade_enabled=true
	porch.distance_fade_begin=20.
	porch.distance_fade_shadow=12.
	porch.distance_fade_length=5.
	mineral.append(host.get_node("Valley/PilgrimRoad").mesh.surface_get_material(0))
	for mesh in host.hillside.step_meshes:mineral.append(mesh.surface_get_material(0))

func advance(delta:float,rain:float):
	elapsed+=delta
	water=move_toward(water,rain,delta/(7. if rain>water else 48.))

func update(host,day:float):
	var rain:float=host.sky.effective_rain
	var state=Vector3(day,rain,water)
	if not last_state.is_equal_approx(state):
		last_state=state
		var moisture=clampf(.19+.18*(1.-day)+water*.63,0.,1.)
		for mist in banks:
			mist.enabled=enabled
			mist.apply_weather(day,rain)
		for mat in mineral:mat.set_shader_parameter("wet",minf(moisture*.79,.44))
		for mat in temple:mat.set_shader_parameter("dampness",lerpf(temple[mat],1.,moisture))
		dock_wood.set_shader_parameter("wet",.32+.55*moisture)
		bridge.roughness=1.-moisture*.48
		for mat in host.weather.materials.values():mat.set_shader_parameter("dew",moisture)
		# Change lantern paper with the matching pool. Never touch global exposure.
		for role in papers:
			papers[role].emission_energy_multiplier=lerpf([.81,.45,.17][role],.026,day)
		var dusk=1.-smoothstep(.02,.44,day)
		window_light.visible=dusk>0.
		window_light.multimesh.mesh.material.set_shader_parameter("dusk",dusk)
	if window_light.visible:
		window_light.multimesh.mesh.material.set_shader_parameter("pulse",.74*flicker(37))
	var focus=1.-.14*clampf(host.tension,0.,1.)
	for i in fixtures.size():
		var lamp=fixtures[i]
		var strength=lerpf(1.,.45,day)
		if lamp.has_meta("lane_pool"):
			var role=lamp.get_meta("lane_pool")
			strength=lerpf(1.,.09,day)
			# Small cooling embers breathe slowly. Leave guide lamps steady.
			if role==2:strength*=.8+.15*sin(elapsed*1.63+i*2.09)
		var pulse:=flicker(i)
		if lamp.get_meta("lane_pool",-1)==0: pulse=lerpf(1.,pulse,.36)
		lamp.light_energy=powers[i]*strength*pulse*focus*.83
		swing(lamp,i,rain)
	# Compose daylight, scripted blackout and flicker before writing to the light.
	var morning:=1.-smoothstep(.1,1.8,absf(host.clock.hour-4.8))
	var envelope=maxf(day,morning*.65)
	for i in host.walk.embers.size():
		var lamp=host.walk.embers[i]
		lamp.light_energy=host.walk.lamp_power(lamp,envelope,float(host.player.unease))*flicker(i+16)*.76
		if host.walk.shades.has(lamp):
			host.walk.shades[lamp].emission_energy_multiplier=lamp.light_energy*lerpf(.48,.08,day)
		swing(lamp,i+16,rain)

## Only explicitly paired hanging fixtures swing. Standing stone lanterns stay fixed.
var hangers:Dictionary={}
var batches:Dictionary={}

func register_batch(visual:MeshInstance3D,batch:MultiMeshInstance3D,index:int):
	batches[visual]=[batch,index]

func register_flame(lamp:OmniLight3D):
	if not lamp.has_meta("hanger"): return
	var fixture:Node3D=lamp.get_meta("hanger")
	var visual:MeshInstance3D=fixture.get_node("Visual")
	hangers[lamp]=[fixture,fixture.transform,lamp.position,visual]

func swing(lamp:OmniLight3D,i:int,wet:float):
	if not hangers.has(lamp): return
	var data:Array=hangers[lamp]
	var fixture:Node3D=data[0]
	var rest:Transform3D=data[1]
	var origin:Vector3=data[2]
	var t:=elapsed*(1.+.013*(i%6))+i*4.61
	var wind:=elapsed+.095*origin.z
	var gust:=pow(maxf(0.,sin(1.36*wind+.7)),4.)
	var roll:=(.103+.12*gust+.032*wet)*sin(t*3.82)+.039*sin(1.54*wind)
	var turn:=Basis.from_euler(Vector3(.074*sin(2.91*t+.8),0.,roll)*intensity)
	var pivot:=rest.origin+Vector3.UP*.15
	fixture.transform=Transform3D(turn*rest.basis,pivot+turn*(rest.origin-pivot))
	lamp.position=pivot+turn*(origin-pivot)+Vector3(.039*sin(7.3*t),.031*sin(6.*t),.023*cos(5.*t))*intensity
	var visual:MeshInstance3D=data[3]
	if batches.has(visual):
		var slot:Array=batches[visual]
		var drawing:MultiMeshInstance3D=slot[0]
		drawing.multimesh.set_instance_transform(slot[1],drawing.global_transform.affine_inverse()*visual.global_transform)

func flicker(index:int) -> float:
	var t=elapsed*(1.+.013*(index%6))+index*4.61
	var dip:=pow(maxf(0.,sin(t*1.06)),10.)
	return 1.+intensity*(.098*sin(t*4.23)+.059*sin(t*8.11+.13)+.028*sin(t*16.4)-.26*dip)

func install_lights(host) -> void:
	var land=host.get_node("Valley")
	waterways=[land.main_river,land.tributary]+host.hillside.channels
	host.sky.autonomous = false
	host.sky.quality = 2
	setup_sky(host.sky)
	host.add_child(host.sky)
	host.town_environment = host.sky.atmosphere
	host.sky_light = host.sky.key
	# Keep a fine cascade across the covered bridge, blend into a softer distant pass.
	host.sky_light.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	host.sky_light.directional_shadow_split_1=.25
	host.sky_light.directional_shadow_blend_splits=true
	host.sky_light.directional_shadow_max_distance=36.
	host.sky_light.directional_shadow_fade_start=.79
	var porch=host.point_light(Vector3.ZERO,Color("#ffc272"),1.9,5.5)
	# A narrow cool return on the upper drum rim. The story pulse remains separate.
	var rim=host.point_light(host.clock.get_node("DrumPavilion/Drum/FrontRim").global_position+Vector3(.48,.56,.68),Color("a5c1ca"),.58,1.92)
	rim.distance_fade_enabled=true
	rim.distance_fade_begin=15.
	rim.distance_fade_length=5.
	bind(host,host.town.get_node("Terraces"),porch)
	host.regions.inn.follow(porch,Transform3D(Basis.IDENTITY,Vector3(2.63,2.125,0)))
	host.desk_light=host.point_light(Vector3.ZERO,Color("#e49856"),1.1,5)
	host.regions.inn.follow(host.desk_light,Transform3D(Basis.IDENTITY,Vector3(-.67,2.465,0)))
	host.point_light(Vector3(-8.26,1.54,-11.48),Color("#efc080"),.56,2.4)
	host.point_light(Vector3(-3.82,1.95,-2.85),Color("#8dabc1"),.39,5.2)
	host.point_light(Vector3(3.40,1.23,-21.05),Color("#9dbacb"),.54,6.8)
	host.point_light(Vector3(10.64,1.65,-22.8),Color("#7392aa"),.38,5.5)

func update_lighting(host) -> void:
	var observer=host.get_viewport().get_camera_3d()
	if observer:host.visual_budget.update(observer.global_position)
	host.hillside.update_groves(host.player.camera.global_position)
	# Keep town shadows intact and hold the near cascade at nine metres.
	var reach=lerpf(36.,26.,smoothstep(31.,55.,host.player.global_position.x))
	if host.player.xr:reach*=.68
	if not is_equal_approx(reach,host.sky_light.directional_shadow_max_distance):
		host.sky_light.directional_shadow_max_distance=reach
		host.sky_light.directional_shadow_split_1=9./reach
	var east:float= host.player.global_position.x
	var hillside_blend := smoothstep(20.0, 33.0, east)
	var valley := hillside_blend * (1.0 - smoothstep(5.0, 20.0, absf(east - 40.0)))
	var day: float = host.clock.daylight()
	host.weather.lighting(day)
	host.court_echo.lighting(day)
	for sheet in host.hillside.waterfalls:
		if not is_equal_approx(sheet.daylight,day):sheet.daylight = day
	for river in waterways:
		if not is_equal_approx(river.daylight, day):
			river.daylight = day
	var ridge := smoothstep(6.,22.,host.player.global_position.y)
	relight(host,day,hillside_blend,valley,ridge)
	update(host,day)
	host.director.apply(host.town_environment,host.player.global_position,host.clock.hour,day,host.cycle,host.tension)
