extends Node3D
var steam:=MeshInstance3D.new()

func piece(bottom:float,top:float,height:float,y:float,color:Color):
	var obj:=MeshInstance3D.new()
	var shape:=CylinderMesh.new()
	shape.radial_segments=12
	shape.bottom_radius=bottom
	shape.top_radius=top
	shape.height=height
	obj.mesh=shape
	var glaze:=StandardMaterial3D.new()
	glaze.albedo_color=color
	glaze.roughness=.29
	obj.material_override=glaze
	obj.position.y=y
	add_child(obj)

func _ready():
	piece(.105,.115,.016,.009,Color("85998a"))
	piece(.045,.089,.09,.062,Color("b6cabb"))
	piece(.09,.091,.006,.109,Color("dfd2a5"))
	piece(.08,.08,.003,.113,Color("542a16"))
	var veil:=QuadMesh.new()
	veil.size=Vector2(.32,.56)
	steam.mesh=veil
	steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mist:=ShaderMaterial.new()
	mist.shader=preload("res://assets/tea_steam.gdshader")
	steam.material_override=mist
	steam.position.y=.39
	steam.hide()
	add_child(steam)

func update_heat(town):
	steam.visible=town.quest.tally(town.found)>=2 and not town.clock.is_night() and not town.exploration.rite.released()
	if steam.visible and town.visible_from_player(global_position+Vector3.UP*.2):
		town.captions.show("tea","沈照　刚才这碗茶还是凉的。",12)
	else:
		town.captions.clear("tea")
