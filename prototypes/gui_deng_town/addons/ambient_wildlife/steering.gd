@tool
extends RefCounted

# All simulation quantities are habitat-local metres. Food slots have one owner.
const RADIUS={"crow":.149,"sparrow":.06,"rat":.104,"cat":.19,"fish":.103,"frog":.106,"snake":.041,"bat":.146,"dragonfly":.052,"moth":.035,"firefly":.021}
const WALK={"rat":.36,"crow":.29,"sparrow":.24,"cat":.43,"fish":.48}
var agents:Array=[]
var centers:=PackedVector3Array()
var patches:Array=[]
var meals:=0
var detours:=0
var yields:=0
var radius:float
var query=PhysicsShapeQueryParameters3D.new()
var sphere=SphereShape3D.new()
var space:PhysicsDirectSpaceState3D

func setup(h):
	radius=RADIUS.get(h.species,.02)*h.size_factor
	sphere.radius=radius
	query.shape=sphere
	query.collision_mask=h.obstacle_mask
	centers=h.homes.duplicate()
	for i in h.homes.size():
		agents.append({"pos":h.homes[i],"yaw":0.,"init":false,"phase":h.phases[i],"side":0,"bypass":Vector3.ZERO,"hold":0.,
			"travel":0.,"speed":0.,"goal":-1,"eat":0.,"delay":.48+1.83*absf(sin(h.phases[i])),"time":0.})
	if not WALK.has(h.species):return
	for p in h.food_points:add_food(p)
	if patches.is_empty():
		for i in agents.size():
			var a:float=h.phases[i]+i*2.4
			var reach:float=minf(maxf(.22,h.radius*.63),WALK[h.species]*2.)
			add_food(h.homes[i]+Vector3(sin(a),0,cos(a))*reach)
			add_food(h.homes[i]-Vector3(sin(a),0,cos(a))*reach*.79)

func add_food(point:Vector3):
	patches.append({"pos":point,"owner":-1,"cool":0.})

func begin(h):
	space=null
	if h.showcase or h.reaction=="freeze":return
	if h.obstacle_mask and not Engine.is_editor_hint() and h.is_inside_tree() and Engine.is_in_physics_frame():
		space=h.get_world_3d().direct_space_state
		var scale_by=h.global_basis.get_scale().abs()
		sphere.radius=radius*scale_by[scale_by.max_axis_index()]
		query.collision_mask=h.obstacle_mask
	for patch in patches:patch.cool=maxf(0.,patch.cool-h.step)

func release_slot(a,delay):
	if a.goal>=0:patches[a.goal].owner=-1
	a.goal=-1
	a.delay=delay
	a.eat=0.
	a.time=0.

func forage(h,i,a):
	var dt:float=h.step
	a.delay-=dt
	if a.goal<0 and a.delay<=0.:
		var best=INF
		for j in patches.size():
			var patch=patches[j]
			if patch.owner>=0 or patch.cool>0.:continue
			var cost:float=a.pos.distance_to(patch.pos)
			if cost<best:
				best=cost
				a.goal=j
		if a.goal>=0:patches[a.goal].owner=i
		else:a.delay=.42
	if a.goal<0:return a.pos
	var slot=patches[a.goal]
	a.time+=dt
	if a.pos.distance_to(slot.pos)<radius*.72+.025:
		a.eat+=dt
		if a.eat>.85+.47*absf(sin(a.phase)):
			meals+=1
			slot.cool=7.+2.*sin(a.phase)
			release_slot(a,1.+absf(cos(a.phase)))
		return a.pos
	if a.time>8.:
		release_slot(a,1.2)
		return a.pos
	return slot.pos

func clear_path(h,at:Vector3,motion:Vector3)->bool:
	if not space or motion.length_squared()<.0000001:return true
	var lift=0. if h.species in ["bat","fish","moth","firefly","dragonfly"] else radius+.029
	query.transform=Transform3D(Basis.IDENTITY,h.to_global(at+Vector3.UP*lift))
	query.motion=h.global_basis*motion
	return space.cast_motion(query)[0]>=.999

func avoid(h,i,a,direction:Vector3,step:float)->Vector3:
	var look=maxf(step,radius*1.42)
	# Retain the chosen tangent briefly instead of flipping at the corner.
	a.hold-=h.step
	if a.hold>0. and direction.dot(a.bypass)>-.45 and clear_path(h,a.pos,a.bypass*step):
		return a.bypass
	if clear_path(h,a.pos,direction*look):
		a.side=0
		return direction
	if a.side==0:
		detours+=1
		a.side=1 if i%2 else -1
	for angle in [.56,1.04,1.55,1.9]:
		for sign_by in [a.side,-a.side]:
			var option=direction.rotated(Vector3.UP,sign_by*angle)
			if clear_path(h,a.pos,option*look):
				a.side=sign_by
				a.hold=.16
				a.bypass=option
				return option
	return Vector3.ZERO

func steer(h,i:int,desired:Vector3,heading:float,can_feed:bool,max_speed:float)->Vector3:
	var a=agents[i]
	var dt:float=minf(h.step,.1)
	if not a.init or h.showcase or dt<=0.:
		centers[i]=desired
		a.pos=desired
		a.yaw=heading
		a.init=true
		return desired
	if h.reaction=="freeze":return a.pos
	var seeking:bool=can_feed and h.foraging and not patches.is_empty() and h.reaction=="" and not h.near and h.behavior==""
	if seeking:
		desired=forage(h,i,a)
		max_speed=WALK[h.species]*h.size_factor
	elif a.goal>=0:release_slot(a,.75)
	var delta:Vector3=desired-a.pos
	var push=Vector3.ZERO
	var close=[]
	if h.separation>0.:
		var space_by:float=radius*2.23*h.separation
		var cutoff:=space_by+max_speed*dt
		var range_squared:=cutoff*cutoff
		var pos:Vector3=a.pos
		for j in centers.size():
			if i==j or pos.distance_squared_to(centers[j])>=range_squared:continue
			var diff:Vector3=pos-centers[j]
			var gap:=diff.length()
			close.append(diff)
			if gap>=space_by:continue
			if gap<.0001:diff=Vector3(cos(a.phase),0,sin(a.phase))
			var away=diff.normalized()
			push+=away*(space_by-gap)
			if away.dot(delta.normalized())<-.6:
				push+=away.cross(Vector3.UP)*radius*.97
		if push.length_squared()>.000001:yields+=1
	var step:=minf(max_speed*dt,delta.length()+push.length())
	var course:Vector3=(delta.limit_length(radius)+push*2.).normalized()
	if step>.00001:course=avoid(h,i,a,course,step)
	var walking:bool=h.species in ["cat","rat","crow","sparrow"] and (seeking or h.species in ["cat","rat"])
	if course.length_squared()>.00001 and step>.0001:
		var target:=atan2(course.x,course.z)
		if walking or h.species=="fish":heading=target
		if walking:step*=maxf(0.,cos(target-a.yaw))
	elif seeking:heading=a.yaw
	a.yaw=rotate_toward(a.yaw,heading,dt*(6. if walking else 11.))
	var movement:Vector3=course*step
	# Clamp the accepted displacement, not just its preferred direction.
	for diff in close:
		var gap:float=diff.length()
		var inward:float=-movement.dot(diff.normalized())
		if inward>0.:
			movement*=clampf((gap-2.*radius*h.separation)/inward,0.,1.)
	a.pos+=movement
	centers[i]=a.pos
	a.travel+=movement.length()
	a.speed=move_toward(a.speed,movement.length()/dt,dt*5.)
	return a.pos

func reset(h):
	agents.clear()
	patches.clear()
	meals=0
	yields=0
	detours=0
	setup(h)
