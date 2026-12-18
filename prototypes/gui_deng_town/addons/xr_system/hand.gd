extends Node3D
## Aim-space visual proxy. No collision body and no ownership of quest objects.
var beam:MeshInstance3D
var flames:Array[MeshInstance3D]=[]
var held:Node3D
var pickup

func block(at:Vector3,dimensions:Vector3,color:Color,glow:=false)->MeshInstance3D:
	var node=MeshInstance3D.new()
	var box=BoxMesh.new()
	box.size=dimensions
	var mat=StandardMaterial3D.new()
	mat.albedo_color=color
	if glow:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	box.material=mat
	node.mesh=box
	node.position=at
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func build(right:bool):
	if right:
		pickup=load("res://addons/xr_system/grab.gd").new()
		pickup.configure_quest()
		get_parent().add_child(pickup)
		beam=block(Vector3.ZERO,Vector3(.0015,.0015,1.),Color("ddca9c"),true)
		beam.hide()
	else:
		for i in 3:
			var wick=block(Vector3(.03+.019*(i-1),.001,.152),Vector3(.009,.015,.01),Color("febe55"),true)
			wick.rotation.z=PI/4.
			flames.append(wick)

func grip(down:bool):
	if not down and held:
		pickup.drop_object()
		held.queue_free()
		held=null

func carry(source:Node3D):
	held=pickup.present(source)

func aim(body:CharacterBody3D,point:Vector3)->bool:
	var origin=global_position
	var forward=-global_basis.z
	var along=(point-origin).dot(forward)
	var hit=body.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin+forward*2.3,body.collision_mask,[body.get_rid()]))
	var distance=2.3 if hit.is_empty() else origin.distance_to(hit.position)
	var aligned=along>.05 and along<=distance+.035 and point.distance_to(origin+along*forward)<.18
	beam.visible=true
	beam.scale.z=along if aligned else distance
	beam.position.z=-beam.scale.z*.5
	beam.mesh.material.albedo_color=Color("70e8c9") if aligned else Color("ddca9c")
	return aligned
