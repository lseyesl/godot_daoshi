@tool
extends RefCounted
# Local metres, like steering.gd. Routes are hints, never rewritten on the resource.
const Terrain=preload("terrain.gd")
var origins:=PackedVector3Array()
var targets:=PackedVector3Array()
var velocity:=Vector3.ZERO
var previous:=Vector3.ZERO
var tracking:=false

func clear():
	origins.clear()
	targets.clear()
	tracking=false
	velocity=Vector3.ZERO

func observe(eye:Vector3,dt:float):
	var delta:=Terrain.flat(eye-previous)
	if not tracking or delta.length()>dt*9.:
		velocity=Vector3.ZERO
	elif dt>0.:
		velocity=velocity.lerp(delta/dt,minf(1.,dt*9.))
	previous=eye
	tracking=true

func closest(h)->float:
	var d:=INF
	for p in h.motion.centers:
		d=minf(d,h.eye.distance_squared_to(p))
	return sqrt(d)

# Sample only on takeoff. Reject slopes, ledges and obstructed arcs.
func landing(h,start:Vector3,end:Vector3):
	if h.obstacle_mask==0 or not Engine.is_in_physics_frame() or not h.is_inside_tree():return end
	var ray=PhysicsRayQueryParameters3D.create(h.to_global(end+Vector3.UP*.9),h.to_global(end-Vector3.UP*.98),h.obstacle_mask)
	var space=h.get_world_3d().direct_space_state
	var floor_hit=space.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y<cos(deg_to_rad(h.slope_degrees)):return null
	end=h.to_local(floor_hit.position)+Vector3.UP*.009
	var apex:Vector3=h.to_global(start.lerp(end,.5)+Vector3.UP*1.55)
	for foot in [start,end]:
		ray.from=h.to_global(foot+Vector3.UP*.13)
		ray.to=apex
		if not space.intersect_ray(ray).is_empty():return null
	return end

func scatter(h):
	origins=h.motion.centers.duplicate()
	targets.clear()
	var center:=Vector3.ZERO
	for p in origins:center+=p
	center/=origins.size()
	var away:=Terrain.flat(center-h.eye).normalized()
	if away.is_zero_approx():away=Vector3.FORWARD
	# Favour a side of the incoming path rather than flying along it.
	var forward:=away
	if velocity.length()>.25 and velocity.dot(away)>0.:
		forward=velocity.normalized().lerp(away,.25).normalized()
	var flank:=forward.cross(Vector3.UP)
	if flank.dot(h.route)<0.:flank=-flank
	var reach:=clampf(h.route.length(),2.5,3.5)
	for i in origins.size():
		var p:=origins[i]
		var side:Vector3=flank if (p-center).dot(flank)>-.22 else -flank
		var shift:float=.62+.28*cos(h.phases[i])
		var goal=p
		for scale_by in [1.,.78,.56]:
			for sign_by in [1.,-1.]:
				var offset:Vector3=side*reach*scale_by*sign_by+forward*shift
				if offset.dot(away)<-.1:continue
				var aim:Vector3=Terrain.flat(p+offset)
				if absf((aim-h.eye).dot(flank))<1.25:continue
				var hit=landing(h,p,aim)
				if hit!=null:
					goal=hit
					break
			if goal!=p:break
		targets.append(goal)

# On a second approach, ground animals leave cover from their current position.
# Keep using terrain steering (including step limits and obstacle checks).
func move_cover(h):
	origins=h.motion.centers.duplicate()
	targets.clear()
	for p in origins:
		var away:=Terrain.flat(p-h.eye).normalized()
		if away.is_zero_approx():away=h.away
		var goal:Vector3=p+away*(1.25 if h.species=="snake" else 1.68)
		if h.motion.space and Engine.is_in_physics_frame():
			var delta:Vector3=goal-p
			goal=p
			for angle in [0.,.74,-.74,1.26,-1.26]:
				var offset:=delta.rotated(Vector3.UP,angle)
				var floor_pos=Terrain.floor_at(h,p+offset,.35,.42)
				if floor_pos!=null and h.motion.clear_path(h,p,offset.limit_length(.32)):
					goal=floor_pos
					break
		targets.append(goal)

func cover(h,i:int)->Vector3:
	if not targets.is_empty():return targets[i]
	return h.homes[i]+h.route
