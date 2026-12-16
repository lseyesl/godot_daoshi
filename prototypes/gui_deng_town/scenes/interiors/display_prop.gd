@tool
extends RefCounted

# Copy only the visual. Never add a collectible, its collision or its scripts.
static func build(room,wood,origin:Vector3,key:String)->float:
	var packed=load(preload("res://scenes/parts/modules.gd").path(key))
	var source=packed.instantiate()
	var node=source.find_children("*","MeshInstance3D",true,false)[0]
	var visual=MeshInstance3D.new()
	visual.name="DisplayProp"
	visual.mesh=node.mesh
	visual.material_override=node.material_override
	visual.transform=node.transform
	visual.layers |= 1<<16
	source.free()
	var box=visual.transform*visual.get_aabb()
	var factor=minf(1.,.78/maxf(box.size.x,box.size.z))
	var offset=.77 if box.size.y*factor<.56 else 0.
	if offset>0:
		wood.box(origin+Vector3.UP*.73,Vector3(.88,.08,.86),"835232")
		for x in [-.35,.35]:
			for z in [-.34,.34]:
				wood.box(origin+Vector3(x,.35,z),Vector3(.075,.7,.075),"573524")
	visual.transform=visual.transform.scaled(Vector3.ONE*factor)
	visual.position+=origin+Vector3.UP*offset-Vector3(box.get_center().x,box.position.y,box.get_center().z)*factor
	room.add_child(visual)
	return offset+box.size.y*factor
