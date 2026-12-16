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
var bridge:StandardMaterial3D
var elapsed:=0.
var water:=0.
var last_state:=Vector3(-1,-1,-1)
var intensity:=1.
var enabled:=true:
	set(value):
		enabled=value
		last_state=Vector3(-1,-1,-1)

func bank(parent:Node3D,title:String,p:Vector3,size:Vector3,density:float,color:String,wind:Vector2):
	var mist=Bank.new()
	mist.name=title
	mist.clear_radius=2.75
	mist.position=p
	mist.size=size
	mist.density=density
	mist.night_color=Color(color)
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
	bank(group,"Lane",Vector3(-1,1.36,10),Vector3(7,1.4,14),.042,"526478",Vector2(.11,.05))
	bank(group,"Canal",Vector3(6,.76,-24),Vector3(8,2.4,16),.062,"577c84",Vector2(.08,-.24))
	bank(group,"Bamboo",Vector3(54,12.84,-46),Vector3(22,3.7,13),.067,"537d77",Vector2(.26,-.11))
	bank(group,"Ravine",Vector3(72,14,-55),Vector3(39,7.2,17),.039,"577181",Vector2(.43,.13))
	bank(group,"HighCloud",Vector3(89,24,-62),Vector3(52,6.7,14),.046,"657f91",Vector2(.61,.04))
	bank(group,"Graves",Vector3(74.2,20.23,-23.75),Vector3(12,1.63,10),.116,"687e99",Vector2(-.13,.04))
	bank(group,"Steps",Vector3(97,31.63,-27),Vector3(9,2.6,13),.064,"5e738b",Vector2(.06,-.29))
	bank(group,"Court",Vector3(122,32.56,-28),Vector3(19,1.3,17),.039,"647883",Vector2(-.14,.06))
	papers=quarter.paper_glows
	window_light=quarter.paper_light
	for parent in [quarter,host.get_node("Valley")]:
		for child in parent.get_children():
			if child is OmniLight3D and child.has_meta("ambient_flame"):
				fixtures.append(child)
				powers.append(child.light_energy)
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
		var moisture=clampf(.07+.18*(1.-day)+water*.72,0.,1.)
		for mist in banks:
			mist.enabled=enabled
			mist.apply_weather(day,rain)
		for mat in mineral:mat.set_shader_parameter("wet",minf(moisture*.79,.44))
		for mat in temple:mat.set_shader_parameter("dampness",lerpf(temple[mat],1.,moisture))
		bridge.roughness=1.-moisture*.48
		for mat in host.weather.materials.values():mat.set_shader_parameter("dew",moisture)
		# Change lantern paper with the matching pool. Never touch global exposure.
		for role in papers:
			papers[role].emission_energy_multiplier=lerpf([1.05,.61,.235][role],.078,day)
		var dusk=1.-smoothstep(.02,.44,day)
		window_light.visible=dusk>0.
		window_light.multimesh.mesh.material.set_shader_parameter("dusk",dusk)
	if window_light.visible:
		window_light.multimesh.mesh.material.set_shader_parameter("pulse",flicker(37))
	var focus=1.-.14*clampf(host.tension,0.,1.)
	for i in fixtures.size():
		var lamp=fixtures[i]
		var strength=lerpf(1.,.45,day)
		if lamp.has_meta("lane_pool"):
			var role=lamp.get_meta("lane_pool")
			strength=lerpf(1.,.09,day)
			# Small cooling embers breathe slowly. Leave guide lamps steady.
			if role==2:strength*=.8+.15*sin(elapsed*1.63+i*2.09)
		lamp.light_energy=powers[i]*strength*flicker(i)*focus
	for i in host.walk.embers.size():
		# set_lamps restores the day and scripted blackout envelope before this pass.
		host.walk.embers[i].light_energy*=flicker(i+16)

func flicker(index:int):
	var t=elapsed+index*1.673
	return 1.+intensity*(.041*sin(t*3.4)+.022*sin(t*8.1+.91)+.014*sin(t*13.2))
