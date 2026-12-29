@tool
extends RefCounted

# All simulation quantities are habitat-local metres. Food slots have one owner.
const RADIUS={"crow":.149,"sparrow":.06,"rat":.104,"cat":.19,"fish":.103,"frog":.106,"snake":.041,"bat":.146,"dragonfly":.052,"moth":.035,"firefly":.021}
const WALK={"rat":.36,"crow":.29,"sparrow":.24,"cat":.43,"fish":.48}
const Terrain=preload("terrain.gd")
var adjacent:Array[Vector4]=[]
var cross_yields:=0
var contacts:=0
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
		agents.append({"terrain":Terrain.new(),"pos":h.homes[i],"yaw":0.,"init":false,"phase":h.phases[i],"side":0,"bypass":Vector3.ZERO,"hold":0.,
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

func gather(h):
	adjacent.clear()
	if not h.cross_habitat or h.separation<=0. or not h.is_inside_tree() or Engine.is_editor_hint():return
	var own_scale:float=h.global_basis.x.length()
	for other in h.get_tree().get_nodes_in_group(&"wildlife_neighbors"):
		if other==h or not other.cross_habitat or not other.motion or other.showcase or other.separation<=0.:continue
		if other.get_world_3d()!=h.get_world_3d() or other.detail!=0 or not other.root.is_visible_in_tree():continue
		var reach:float=(h.radius+h.route.length()+3.)*own_scale+(other.radius+other.route.length()+3.)*other.global_basis.x.length()
		if h.global_position.distance_squared_to(other.global_position)>reach*reach:continue
		var to_here=h.global_transform.affine_inverse()*other.global_transform
		for center in other.motion.centers:
			var pt=to_here*center
			adjacent.append(Vector4(pt.x,pt.y,pt.z,other.motion.radius*to_here.basis.x.length()))

func begin(h):
	space=null
	if h.showcase or h.reaction=="freeze":return
	gather(h)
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
	if a.time>14.:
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
	# Hold the current feeding spot to watch, without sliding back to the spawn.
	if h.activity==h.Activity.WATCH and h.species in ["crow","sparrow","rat"]:desired=a.pos
	# Recheck during the flight, including scripted reverse flights and sudden turns.
	if h.cautious and h.species in ["crow","sparrow","bat"] and not can_feed:
		var ahead:Vector3=h.eye+h.refuge.velocity.limit_length(4.)*.26
		var radial:=Terrain.flat(a.pos-ahead)
		if radial.length_squared()<1.55*1.55 and absf(a.pos.y-h.eye.y)<2.65:
			if radial.is_zero_approx():radial=Vector3.RIGHT
			desired+=radial.normalized()*(1.55-radial.length())*1.75
	var ground:bool=h.terrain_navigation and space!=null and (h.species in ["cat","rat"] or (h.species in ["crow","sparrow"] and can_feed))
	if ground:desired=a.terrain.waypoint(h,a.pos,desired)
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
			close.append([diff,2.*radius*h.separation])
			if gap>=space_by:continue
			if gap<.0001:diff=Vector3(cos(a.phase),0,sin(a.phase))
			var away=diff.normalized()
			push+=away*(space_by-gap)
			if away.dot(delta.normalized())<-.6:
				push+=away.cross(Vector3.UP)*radius*.97
		for neighbor in adjacent:
			var diff:Vector3=pos-Vector3(neighbor.x,neighbor.y,neighbor.z)
			var gap:=diff.length()
			var minimum:float=(radius+neighbor.w)*h.separation
			if gap>minimum*1.72+max_speed*dt:continue
			close.append([diff,minimum])
			if gap>minimum*1.72:continue
			cross_yields+=1
			var away:=diff.normalized() if gap>.0001 else Vector3(cos(a.phase),0,sin(a.phase))
			var urgency:=clampf((minimum*1.72-gap)/(minimum*.72),0.,1.)
			push+=away*radius*urgency*.71
			if away.dot(delta.normalized())<-.2:push+=away.cross(Vector3.UP)*radius*(.34+urgency)
		if push.length_squared()>.000001:yields+=1
	var step:=minf(max_speed*dt,delta.length()+push.length())
	var course:Vector3=(delta.limit_length(radius)+push*2.).normalized()
	if step>.00001 and not (ground and a.terrain.supported):course=avoid(h,i,a,course,step)
	var walking:bool=h.species in ["cat","rat","crow","sparrow"] and (seeking or h.species in ["cat","rat"])
	if course.length_squared()>.00001 and step>.0001:
		var target:=atan2(course.x,course.z)
		if walking or h.species=="fish":heading=target
		if walking:step*=maxf(0.,cos(target-a.yaw))
	elif seeking:heading=a.yaw
	a.yaw=rotate_toward(a.yaw,heading,dt*(6. if walking else 11.))
	var movement:Vector3=course*step
	# Clamp the accepted displacement, not just its preferred direction.
	for pair in close:
		var diff:Vector3=pair[0]
		var gap:float=diff.length()
		var inward:float=-movement.dot(diff.normalized())
		if inward>0.:
			movement*=clampf((gap-pair[1])/inward,0.,1.)
	if ground and movement.length_squared()>.00000001:
		movement=a.terrain.settle(h,a.pos,a.pos+movement)-a.pos
	a.pos+=movement
	centers[i]=a.pos
	a.travel+=movement.length()
	a.speed=move_toward(a.speed,movement.length()/dt,dt*5.)
	return a.pos

func reset(h):
	adjacent.clear()
	contacts=0
	cross_yields=0
	agents.clear()
	patches.clear()
	meals=0
	yields=0
	detours=0
	setup(h)

# Surface contact in the actor's own frame. Negative offsets reach down onto a step.
func foot(h,tr:Transform3D,local:Vector3)->float:
	if not h.limb_contacts or not space or h.showcase:return 0.
	var base=tr*local
	var hit=Terrain.floor_at(h,base,h.step_height+.03,h.step_height+.04)
	if hit==null:return 0.
	var dy:float=(hit.y-base.y)/tr.basis.y.length()
	if absf(dy)>.002:contacts+=1
	return clampf(dy,-.072,.105)

var limb_query=PhysicsShapeQueryParameters3D.new()
var limb_shape=SphereShape3D.new()

# Sweep a rounded segment from a joint. Also check projected animal bodies.
func reach(h,i:int,start:Vector3,end:Vector3,width:float)->float:
	if not h.limb_contacts or h.showcase:return 1.
	var ratio:=1.
	if space and start.distance_squared_to(end)>.000001:
		limb_shape.radius=maxf(.003,width*h.global_basis.x.length())
		limb_query.shape=limb_shape
		limb_query.collision_mask=h.obstacle_mask
		limb_query.transform=Transform3D(Basis.IDENTITY,h.to_global(start))
		limb_query.motion=h.global_basis*(end-start)
		ratio=space.cast_motion(limb_query)[0]
	for j in centers.size():
		if i!=j:ratio=minf(ratio,limit_segment(start,end,centers[j],radius,width))
	for b in adjacent:
		ratio=minf(ratio,limit_segment(start,end,Vector3(b.x,b.y,b.z),b.w,width))
	if ratio<.999:contacts+=1
	return ratio

func limit_segment(start:Vector3,end:Vector3,center:Vector3,r:float,width:float)->float:
	var d=end-start
	var offset=center+Vector3.UP*r-start
	var length=d.length()
	if length<.001 or offset.length()>length+r+width:return 1.
	var along=offset.dot(d/length)
	if along<=0.:return 1.
	var discriminant=(r+width)*(r+width)-offset.length_squared()+along*along
	if discriminant<=0.:return 1.
	return clampf((along-sqrt(discriminant))/length,0.,1.)
