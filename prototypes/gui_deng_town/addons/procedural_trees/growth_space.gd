@tool
extends RefCounted
## One physics snapshot per rebuild. All geometry stays in tree coordinates.
var tree: MeshInstance3D
var space: PhysicsDirectSpaceState3D
var excluded: Array[RID] = []
var stats: Dictionary
var limit: int
var wetness := 0.
var preference := Vector3.ZERO

func _init(node: MeshInstance3D, counters: Dictionary):
	tree = node
	space = tree.get_world_3d().direct_space_state
	stats = counters
	limit = node.growth.queries
	for body in tree.find_children("*","CollisionObject3D",true,false):
		excluded.append(body.get_rid())
	if tree.get_parent() is CollisionObject3D:
		excluded.append(tree.get_parent().get_rid())
	var field = tree.influence
	if not is_instance_valid(field) or not field.has_method("sample_world") or not "extent" in field:
		return
	var points := [Vector3.ZERO,Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]
	var values := PackedFloat32Array()
	for offset: Vector3 in points:
		var world := tree.to_global(offset*1.5)
		var p: Vector3 = field.to_local(world)
		if maxf(absf(p.x),absf(p.z))>=field.extent*.5:
			return
		var sample: Color = field.sample_world(world)
		values.append(sample.r if tree.species==2 else sample.a)
		if offset==Vector3.ZERO:
			wetness = sample.r
	preference = Vector3(values[1]-values[2],0,values[3]-values[4]).limit_length()

func permit() -> bool:
	if stats.queries>=limit:
		stats.limit = "queries"
		return false
	stats.queries += 1
	return true

func clear_box(box: AABB,check_ground: bool) -> bool:
	for forbidden: AABB in tree.exclusions:
		if box.intersects(forbidden.abs()):
			return false
	var mask: int = tree.obstacle_mask if tree.avoid else 0
	if check_ground and tree.snap_roots:
		mask |= tree.ground_mask
	if not mask:
		return true
	if not permit():
		return false
	var shape := BoxShape3D.new()
	shape.size = box.size
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = tree.global_transform*Transform3D(Basis.IDENTITY,box.get_center())
	q.exclude = excluded
	q.collision_mask = mask
	return space.intersect_shape(q,1).is_empty()

func clear_segment(a: Vector3,b: Vector3,r: float) -> bool:
	var pad: float = r+tree.clearance
	for box: AABB in tree.exclusions:
		if box.abs().grow(pad).intersects_segment(a,b)!=null:
			return false
	if not tree.avoid or not tree.obstacle_mask:
		return true
	if not permit():
		return false
	var capsule := CapsuleShape3D.new()
	capsule.height = a.distance_to(b)+2.*pad
	capsule.radius = pad
	var pose := Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())),(a+b)*.5)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsule
	q.transform = tree.global_transform*pose
	q.collision_mask = tree.obstacle_mask
	q.exclude = excluded
	return space.intersect_shape(q,1).is_empty()

func floor_at(p: Vector3):
	if not permit():
		return null
	var w := tree.to_global(p)
	var q := PhysicsRayQueryParameters3D.create(w+Vector3.UP*1.35,w-Vector3.UP*1.35,tree.ground_mask,excluded)
	var hit := space.intersect_ray(q)
	return null if hit.is_empty() else tree.to_local(hit.position)
