extends Node3D
## F6 specimen viewer. All geometry is read from baked resources.
const Catalog=preload("catalog.gd")
var grove=Catalog.new()
var eye=Camera3D.new()
var yaw:=.12
var distance:=6.8
var species:=0
var wind:=.8
var label=Label.new()
var specimens:Array[MeshInstance3D]=[]

func _ready():
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("cad2c9")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("edf2fd")
	env.ambient_light_energy=.66
	eye.environment=env
	eye.fov=66
	add_child(eye)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-43,-31,0)
	sun.light_energy=1.08
	sun.shadow_enabled=true
	add_child(sun)
	var earth=MeshInstance3D.new()
	earth.mesh=PlaneMesh.new()
	earth.mesh.size=Vector2(200.,200.)
	var soil=StandardMaterial3D.new()
	soil.albedo_color=Color("83877a")
	earth.mesh.material=soil
	add_child(earth)
	add_child(grove)
	for k in 4:specimens.append(grove.plant(k,Transform3D.IDENTITY))
	add_child(label)
	label.position=Vector2(16,16)
	label.add_theme_color_override("font_color",Color("233736"))
	frame()

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode>=KEY_1 and event.keycode<=KEY_4:species=event.keycode-KEY_1
		if event.keycode==KEY_SPACE:
			wind=0. if wind else .8
			grove.strength(wind)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:distance=maxf(2.,distance*.9)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:distance=minf(50.,distance*1.11)
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		yaw-=event.relative.x*.008
	frame()

func frame():
	eye.position=Vector3(distance*sin(yaw),1.68,distance*cos(yaw))
	eye.look_at(Vector3(.62 if species==2 else 0.,3.12,0.))
	grove.update_view(eye.position)
	for i in specimens.size():specimens[i].visible=i==species
	var item=specimens[species]
	var triangles=maxi(item.mesh.surface_get_array_index_len(0),item.mesh.surface_get_array_len(0))/3
	label.text="1–4  %s     LOD %d     %.1f m     %d tris\nDrag to orbit   /   Wheel to zoom   /   Space for wind  %.1f"%[
		Catalog.NAMES[species],item.get_meta("level"),eye.position.length(),triangles,wind]
