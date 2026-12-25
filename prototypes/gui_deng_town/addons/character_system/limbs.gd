@tool
extends RefCounted
## Analytical two-link solve in skeleton coordinates. Never move the actor root.
static func aim(s: Skeleton3D, i: int, current: Vector3, goal: Vector3, weight: float):
	if current.length_squared()<1e-10 or goal.length_squared()<1e-10:return
	var parent := s.get_bone_parent(i)
	var frame := Quaternion.IDENTITY
	if parent>=0:frame = s.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion()
	var change := frame.inverse()*Quaternion(current.normalized(),goal.normalized())*frame
	var pose := s.get_bone_pose_rotation(i)
	s.set_bone_pose_rotation(i,pose.slerp((change*pose).normalized(),clampf(weight,0.,1.)))

static func solve(s: Skeleton3D, upper: int, lower: int, tip: int, world: Vector3, pole: Vector3, weight: float) -> bool:
	if mini(upper,mini(lower,tip))<0:return false
	if not ancestor(s,tip,lower) or not ancestor(s,lower,upper):return false
	var a := s.get_bone_global_pose(upper).origin
	var b := s.get_bone_global_pose(lower).origin
	var c := s.get_bone_global_pose(tip).origin
	var target := s.to_local(world)
	var direction := (target-a).normalized()
	var u := a.distance_to(b)
	var v := b.distance_to(c)
	if minf(u,v)<.0001 or direction.is_zero_approx():return false
	var distance := clampf(target.distance_to(a),absf(u-v)+.00001,u+v-.00001)
	var along := (u*u-v*v+distance*distance)/(2.*distance)
	var side := pole.slide(direction).normalized()
	if side.is_zero_approx():
		side = direction.cross(Vector3.UP if absf(direction.y)<.9 else Vector3.RIGHT).normalized()
	var elbow := direction*along+side*sqrt(maxf(0.,u*u-along*along))
	var before := s.get_bone_pose_rotation(upper)
	aim(s,upper,b-a,elbow,1.)
	var mid := s.get_bone_global_pose(lower).origin
	aim(s,lower,s.get_bone_global_pose(tip).origin-mid,a+direction*distance-mid,weight)
	s.set_bone_pose_rotation(upper,before.slerp(s.get_bone_pose_rotation(upper),weight))
	return true

static func ancestor(s:Skeleton3D,child:int,parent:int) -> bool:
	while child>=0:
		child = s.get_bone_parent(child)
		if child==parent and parent>=0:return true
	return false
