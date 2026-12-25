extends XRToolsFunctionPickup
## Quest pickup is authorized by the host. Never scan the town for loose bodies.
func configure_quest():
	grab_collision_mask=0
	ranged_collision_mask=0
	ranged_enable=false
	pickup_axis_action="guideng_authorized_grip"
	action_button_action="guideng_authorized_use"
	impulse_factor=0.

func present(source:Node3D)->XRToolsPickable:
	var item=XRToolsPickable.new()
	item.freeze=true
	item.top_level=true
	item.collision_layer=0
	item.collision_mask=0
	item.picked_up_layer=0
	for piece in source.find_children("*","MeshInstance3D",true,false):
		var replica=MeshInstance3D.new()
		replica.mesh=piece.mesh
		replica.material_override=piece.material_override
		replica.transform=source.global_transform.affine_inverse()*piece.global_transform
		replica.position+=Vector3(0,.045,-.16)
		item.add_child(replica)
	add_child(item)
	item.global_transform=global_transform
	_pick_up_object(item)
	return item
