extends RefCounted
## Newest valid point in the same traversal phase wins. Never reuse a closed route.
var history:Array[Dictionary]=[]
var exclusions:Array[AABB]=[]
var capacity:=24

func remember(point:Vector3,phase:String):
	if not history.is_empty() and history.back().phase==phase and history.back().point.distance_to(point)<2.:return
	history.append({"point":point,"phase":phase})
	while history.size()>maxi(1,capacity):history.pop_front()

func allowed(point:Vector3,probe:Callable) -> bool:
	for box in exclusions:
		if box.has_point(point):return false
	return probe.call(point)

func recover(phase:String,entry:Vector3,probe:Callable) -> Vector3:
	for i in range(history.size()-1,-1,-1):
		var item:=history[i]
		if item.phase==phase and allowed(item.point,probe):return item.point
	return entry if allowed(entry,probe) else Vector3.INF

static func clear_at(body:CharacterBody3D,shape:Shape3D,offset:Vector3,point:Vector3) -> bool:
	var space:=body.get_world_3d().direct_space_state
	var ray:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*.18,point-Vector3.UP*.65,body.collision_mask,[body.get_rid()])
	var floor_hit:=space.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y<cos(body.floor_max_angle):return false
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.transform=Transform3D(body.global_basis,point+offset)
	query.collision_mask=body.collision_mask
	query.exclude=[body.get_rid()]
	return space.intersect_shape(query,1).is_empty()
