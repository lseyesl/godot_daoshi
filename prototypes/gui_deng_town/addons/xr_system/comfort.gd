extends RefCounted
## Short blink over continuous walkable ground, with swept body clearance.
func destination(body:CharacterBody3D,shape:CollisionShape3D,target:Vector3)->Vector3:
	var from=body.global_position
	var flat=target-from
	flat.y=0.
	var distance=flat.length()
	if distance<.45 or distance>3.8:return Vector3.INF
	var steps=ceili(distance/.22)
	var space=body.get_world_3d().direct_space_state
	var pos=from
	var query=PhysicsShapeQueryParameters3D.new()
	query.collision_mask=body.collision_mask
	query.exclude=[body.get_rid()]
	query.shape=shape.shape
	for i in range(1,steps+1):
		var next=from+flat.normalized()*distance*i/steps
		next.y=pos.y
		var floor_hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(next+Vector3.UP*.32,next-Vector3.UP*.34,body.collision_mask,[body.get_rid()]))
		if floor_hit.is_empty() or floor_hit.normal.y<cos(body.floor_max_angle):return Vector3.INF
		next=floor_hit.position
		if absf(next.y-from.y)>.55:return Vector3.INF
		var offset=shape.global_position-from
		query.transform=Transform3D(shape.global_basis,pos+offset+Vector3.UP*.075)
		query.motion=next-pos
		if space.cast_motion(query)[0]<.999:return Vector3.INF
		query.motion=Vector3.ZERO
		query.transform.origin=next+offset+Vector3.UP*.055
		if not space.intersect_shape(query,1).is_empty():return Vector3.INF
		pos=next
	if absf(pos.y-target.y)>.2:return Vector3.INF
	return pos+Vector3.UP*.035
