@tool
extends SkeletonModifier3D
## Collision queries are restricted to physics. The modifier projects the
## final blended mesh onto those planes and never moves the actor root.
const Sole = preload("sole.gd")
const Limbs = preload("limbs.gd")
const GAP := .004
var visual
var targets := {}
var soles := {}
var garment = preload("garment.gd").new()
var ground := {}
var locks := {}
var last_action := ""

func setup(v):
	visual = v
	garment.setup(v)
	for side in ["left","right"]:
		var sole = Sole.new()
		sole.setup(v,side)
		if sole.length > 0.0:
			soles[side] = sole
			v.metrics[side+"_sole"] = {"heel":sole.heel,"toe":sole.toe,"height":sole.height,"leg":sole.length,"samples":sole.rows.size()}

func stance(side:String) -> float:
	var key:String = visual.current
	var motion = visual.motion
	if key in ["idle",""]:return 1.0
	if not key in ["walk","run"]:return 0.0
	if not motion.contacts.has(key) or not motion.stance.has(key):return 0.0
	var a:AnimationPlayer = visual.animation
	var clip = a.get_animation(visual.actions[key])
	if clip.length <= 0.0:return 0.0
	var phase:float = a.current_animation_position/clip.length
	var contact:float = motion.contacts[key][0 if side=="left" else 1]
	var t := fposmod(phase-contact,1.0)
	return smoothstep(0.,.035,t)*smoothstep(0.,.05,motion.stance[key]-t)

func sample():
	targets.clear()
	ground.clear()
	if last_action != visual.current:
		locks.clear()
		last_action = visual.current
	if not visual.current in ["","walk","run","idle"] or not visual.is_visible_in_tree():
		locks.clear()
		return
	var s:Skeleton3D = visual.skeleton
	var space:PhysicsDirectSpaceState3D = visual.get_world_3d().direct_space_state
	var forward:Vector3 = visual.global_basis.z.normalized()
	var base:float = visual.global_position.y
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = visual.settings.floor_mask
	if visual.get_parent() is CollisionObject3D:query.exclude = [visual.get_parent().get_rid()]
	garment.sample(visual,space,query)
	var pose := []
	for i in s.get_bone_count():pose.append(s.global_transform*s.get_bone_global_pose(i))
	for side in soles:
		var sole = soles[side]
		var foot := s.to_global(s.get_bone_global_pose(sole.foot).origin)
		var support := stance(side)
		if support <= 0.:locks.erase(side)
		var anchor:Vector3 = locks.get(side,foot)
		if (anchor-foot).slide(Vector3.UP).length() > .13:
			locks.erase(side)
			anchor = foot
		# A pitching heel can project behind its rest footprint.
		var start:float = sole.heel
		var end:float = sole.toe
		for point in sole.points(pose):
			var reach:float = (point-foot).dot(forward)
			start = minf(start,reach)
			end = maxf(end,reach)
		# Include the shin cuff and the swept toe during the next physics tick.
		start = minf(start,-sole.height*1.3) - visual.settings.cuff_margin
		end += .012
		var best := -INF
		var plane := Plane(Vector3.UP,base)
		for reach in [start,0.,sole.toe*.65,end]:
			var probe:Vector3 = anchor+forward*reach
			query.from = Vector3(probe.x,base+.34,probe.z)
			query.to = Vector3(probe.x,base-.36,probe.z)
			var hit := space.intersect_ray(query)
			if hit.is_empty() or hit.normal.y < .7 or absf(hit.position.y-base) > .28:continue
			# Compare tread heights at the ankle. Do not tilt across a riser.
			var surface := Plane(hit.normal,hit.position)
			var level := foot.y-surface.distance_to(foot)/surface.normal.y
			if level > best:
				best = level
				plane = surface
		if best == -INF:
			locks.erase(side)
			continue
		ground[side] = plane
		if support > 0. and foot.y-base < sole.height+.14:
			targets[side] = Vector3(anchor.x,best+sole.height,anchor.z)
			if not locks.has(side):locks[side] = foot

func _process_modification():
	if not visual or not visual.is_visible_in_tree() or soles.is_empty():return
	if not visual.current in ["idle","walk","run"]:return
	var weight:float = visual.settings.ik_weight
	if weight <= 0.:return
	var s:Skeleton3D = visual.skeleton
	var pose := []
	for i in s.get_bone_count():pose.append(s.global_transform*s.get_bone_global_pose(i))
	var goals := {}
	var drop := 0.0
	for side in soles:
		var sole = soles[side]
		var hip:Vector3 = pose[sole.thigh].origin
		var ankle:Vector3 = pose[sole.foot].origin
		var floor_plane:Plane = ground.get(side,Plane(Vector3.UP,visual.global_position.y))
		var samples:PackedVector3Array = sole.points(pose)
		var low := INF
		for point in samples:low = minf(low,point.y-visual.global_position.y)
		var support := stance(side)*(1.-smoothstep(.035,.115,low))
		var turn := Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP,floor_plane.normal),support*weight)
		var shift := Vector3.ZERO
		if locks.has(side):
			shift = (locks[side]-ankle).slide(Vector3.UP).limit_length(.11)*support
		var gap := INF
		for point in samples:
			var p := ankle+shift+turn*(point-ankle)
			gap = minf(gap,floor_plane.distance_to(p)/floor_plane.normal.y)
		# Preserve flight and toe-off. Only the stance foot can be pulled down.
		shift.y = clampf(GAP-gap,-.24*support,.32)
		var goal := ankle+shift*weight
		var delta := hip-goal
		var vertical := sqrt(maxf(0.,sole.length*sole.length-delta.x*delta.x-delta.z*delta.z))
		drop = maxf(drop,delta.y-vertical+.0001)
		goals[side] = [goal,turn]
	var hips:int = visual.bone("Hips")
	if drop > 0.0 and hips >= 0:
		var pelvis := s.get_bone_global_pose(hips)
		pelvis.origin -= s.global_basis.inverse()*Vector3.UP*minf(drop,.18)
		s.set_bone_global_pose(hips,pelvis)
	for side in goals:
		var sole = soles[side]
		var goal:Vector3 = goals[side][0]
		var pole:Vector3 = (pose[sole.shin].origin-pose[sole.thigh].origin).slide((pose[sole.foot].origin-pose[sole.thigh].origin).normalized())
		pole = s.global_basis.inverse()*pole
		if pole.length_squared()<.00001:pole = visual.settings.knee_pole
		if Limbs.solve(s,sole.thigh,sole.shin,sole.foot,goal,pole,1.):
			var foot := s.get_bone_global_pose(sole.foot)
			foot.basis = s.global_basis.inverse()*Basis(goals[side][1])*pose[sole.foot].basis
			s.set_bone_global_pose(sole.foot,foot)

	# A low skirt can hang below the shoe when the shin folds over a tread.
	# Limit the extra correction to the residual overlap after the leg solve.
	var lift := 0.0
	for side in ground:
		var plane:Plane = ground[side]
		if plane.normal.y < .995 or plane.d-visual.global_position.y < .04:continue
		var sole = soles[side]
		if sole.hem.is_empty():continue
		for i in pose.size():pose[i] = s.global_transform*s.get_bone_global_pose(i)
		lift = maxf(lift,.002-sole.hem_gap(pose,plane))
	if lift>0. and hips>=0:
		var pelvis := s.get_bone_global_pose(hips)
		pelvis.origin += s.global_basis.inverse()*Vector3.UP*minf(lift,.022+minf(.018,visual.settings.cuff_margin))*weight
		s.set_bone_global_pose(hips,pelvis)
	garment.solve(s,weight)
