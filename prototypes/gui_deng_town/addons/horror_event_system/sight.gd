extends RefCounted

## Call from a physics tick. True for any unobstructed sample of the upright figure.
static func visible(camera:Camera3D,base:Vector3,mask:int=1,exclude:Array[RID]=[],
		height:=1.78,radius:=.48)->bool:
	if not is_instance_valid(camera) or not camera.is_inside_tree():return true
	var space=camera.get_world_3d().direct_space_state
	var side=camera.global_basis.x*radius
	for y in [.87,.52,.08,1.]:
		for x in [0.,-1.,1.]:
			var p=base+Vector3.UP*height*y+side*x
			if not camera.is_position_in_frustum(p):continue
			var ray=PhysicsRayQueryParameters3D.create(camera.global_position,p,mask,exclude)
			if space.intersect_ray(ray).is_empty():return true
	return false
