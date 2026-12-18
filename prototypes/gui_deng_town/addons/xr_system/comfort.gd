extends RefCounted
## Short blink over continuous walkable ground, with swept body clearance.
var armed:=true
var aiming:=false
var landing:=Vector3.INF

func turn(x:float)->float:
	if absf(x)<.32:armed=true
	if not armed or absf(x)<.72:return 0.
	armed=false
	return -signf(x)*PI/6.

func destination(body:CharacterBody3D,shape:CollisionShape3D,aim:Transform3D)->Vector3:
	var from=body.global_position
	var ray=-aim.basis.z
	var flat=Vector3(ray.x,0,ray.z)
	if flat.length()<.2 or ray.y>.35:return Vector3.INF
	var distance=clampf(3.8+ray.y*3.7,.85,3.8)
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
	return pos+Vector3.UP*.035
