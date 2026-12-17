extends Node3D
const Habitat=preload("habitat.gd")
const TITLES=["乌鸦","麻雀","灰鼠","飞蛾","萤火虫","青蛙","游鱼","蜻蜓","蝙蝠","蜘蛛","蛇","黑猫"]
const RANGE=[1.16,.47,.71,.26,.84,.45,.68,.32,.8,.22,1.28,1.46]
var animal=Habitat.new()
var camera=Camera3D.new()
var ground=MeshInstance3D.new()
var label=Label.new()
var index:=0
var age:=0.
var angle:=.74
var automatic:=true

func _ready():
	var world=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("334548")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("becdd1")
	env.ambient_light_energy=.66
	world.environment=env
	add_child(world)
	for i in 2:
		var light=DirectionalLight3D.new()
		light.rotation_degrees=Vector3(-49,26,0) if not i else Vector3(-33,-154,0)
		light.light_color=Color("ffe1b4") if not i else Color("a4cce3")
		light.light_energy=.82 if not i else .94
		light.shadow_enabled=i==0
		light.directional_shadow_max_distance=9.
		add_child(light)
	ground.mesh=PlaneMesh.new()
	ground.mesh.size=Vector2(80,80)
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("424849")
	mat.roughness=.96
	ground.material_override=mat
	add_child(ground)
	camera.fov=43.
	camera.near=.012
	add_child(camera)
	animal.automatic=false
	animal.showcase=true
	animal.count=1
	animal.route=Vector3(0,0,1.6)
	add_child(animal)
	label.position=Vector2(23,20)
	label.add_theme_font_size_override("font_size",20)
	add_child(label)
	select(0)

func select(i):
	index=wrapi(i,0,TITLES.size())
	age=0.
	animal.species=Habitat.SPECIES[index]
	animal.count=12 if index==4 else 1
	animal.radius=.31 if index==4 else 0.
	animal.behavior="guide" if index==11 else ""
	animal.rebuild()
	ground.visible=index in [0,1,2,5,10,11]
	label.text="%02d   %s    /    %s    ·    ←  →     Space"%[index+1,TITLES[index],animal.species.to_upper()]
	step(0.)

func step(dt):
	age+=dt
	animal.advance(dt,Vector3(.3,.48,4.) if age<.8 else Vector3(.6,.48,1.))
	var p=Vector3.ZERO
	if index==11:p=animal.actor.rig.position+Vector3.UP*.27
	elif index!=4:p=animal.parts.body.multimesh.get_instance_transform(0).origin
	if index==10:p=p.lerp(animal.parts["14"].multimesh.get_instance_transform(0).origin,.48)
	if index==2:p.y+=.035
	var dist=RANGE[index]
	var view=angle+(1.38 if index==6 else 0.)
	if index==10:dist=1.48
	if index<2:dist*=1.+.82*smoothstep(.8,1.4,age)*(1.-smoothstep(5.4,6.,age))
	var high=.38 if index not in [3,6,7,8,10] else .87
	camera.position=p+Vector3(sin(view),high,cos(view))*dist
	camera.look_at(p)

func _process(delta):
	if automatic:step(delta)

func _unhandled_key_input(e):
	if not e.pressed:return
	match e.keycode:
		KEY_LEFT:select(index-1)
		KEY_RIGHT:select(index+1)
		KEY_SPACE:select(index)
		KEY_A:angle-=.17
		KEY_D:angle+=.17
