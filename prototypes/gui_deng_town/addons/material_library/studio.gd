@tool
extends Node3D
const Lib=preload("library.gd")
var camera:=Camera3D.new()
var sun:=DirectionalLight3D.new()
var sky:=WorldEnvironment.new()
var props:=Node3D.new()

func _ready():
	add_child(camera)
	add_child(sun)
	add_child(sky)
	add_child(props)
	sky.environment=Environment.new()
	var env=sky.environment
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	sun.rotation_degrees=Vector3(-48,-32,0)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.current=true
	lighting(false)

func lighting(night:bool):
	var env=sky.environment
	env.background_color=Color("131e2c") if night else Color("31363a")
	env.ambient_light_color=Color("9bb8dd") if night else Color("e6eeff")
	env.ambient_light_energy=.42 if night else .76
	sun.light_color=Color("adcdfa") if night else Color("ffe6bf")
	sun.light_energy=.42 if night else 1.55

func orbit(degrees:float,center:=Vector3.ZERO):
	camera.position=center+Vector3(0,2.4,6).rotated(Vector3.UP,deg_to_rad(degrees))
	camera.look_at(center)

func part(mesh:Mesh,mat:Material,p:Vector3):
	var view:=MeshInstance3D.new()
	view.mesh=mesh
	view.material_override=mat
	view.position=p
	props.add_child(view)
	return view

func box(mat:Material,p:Vector3,s:Vector3):
	var view=part(BoxMesh.new(),mat,p)
	view.scale=s
	return view

func model(mat:Material,shape:int,p:=Vector3.ZERO):
	match shape:
		0:
			var ball:=SphereMesh.new()
			ball.radius=.89
			ball.height=1.78
			part(ball,mat,p)
		1:
			box(mat,p,Vector3(2.,1.65,.045))
		2:
			box(mat,p+Vector3(.0,0,-.45),Vector3(1.85,1.72,.09))
			box(mat,p+Vector3(-.91,0,.12),Vector3(.09,1.72,1.23))
			box(mat,p+Vector3(0,-.85,.1),Vector3(1.92,.06,1.25))
		3:
			for x in [-.68,.68]:box(mat,p+Vector3(x,-.11,0),Vector3(.31,1.6,.31))
			box(mat,p+Vector3(0,.64,0),Vector3(2.03,.32,.34))

func preview(item,shape:int,rotation_deg:float,night:bool,state:int):
	if state==3:
		item=item.duplicate(false)
		item.parameters=item.parameters.duplicate()
		item.parameters.wet=0.
	for child in props.get_children():child.free()
	var mat=Lib.make(item)
	if state in [1,2]:
		# Local synthetic field shared only by this preview.
		var data:=Image.create(32,32,false,Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var pool:=1.-smoothstep(.05,.7,Vector2(x-16,y-16).length()/16.)
				data.set_pixel(x,y,Color(0,pool,1,1))
		var tex:=ImageTexture.create_from_image(data)
		mat.set_shader_parameter("extent",3.)
		mat.set_shader_parameter("field_inverse",Transform3D.IDENTITY)
		mat.set_shader_parameter("weather_data",tex)
		mat.set_shader_parameter("zones",tex)
		mat.set_shader_parameter("surface_water",1. if state==1 else .72)
		mat.set_shader_parameter("wet",.64 if state==1 else .43)
		mat.set_shader_parameter("rainfall",Vector2(1,1.35) if state==1 else Vector2.ZERO)
	model(mat,shape)
	if shape==1 and item.category=="石材":
		props.get_child(0).rotation.x=-PI*.5
	camera.size=2.65
	orbit(rotation_deg)
	if shape==1 and item.category=="石材":
		camera.position=Vector3(0,6,3).rotated(Vector3.UP,deg_to_rad(rotation_deg))
		camera.look_at(Vector3.ZERO)
	lighting(night)
