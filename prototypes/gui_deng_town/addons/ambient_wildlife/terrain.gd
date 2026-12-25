@tool
extends RefCounted

# Lazy four-connected A*. Only expand a few nodes per physics tick.
const STEPS=[Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]
var frontier:Dictionary={}
var cost:Dictionary={}
var points:Dictionary={}
var parents:Dictionary={}
var path:Array[Vector3]=[]
var destination:=Vector3.ZERO
var retry:=0.
var solving:=false
var supported:=false
var checked:=false
var expanded:=0
var solved:=0
var cell:=.15

static func floor_at(h,p:Vector3,up:float,down:float):
	var ray=PhysicsRayQueryParameters3D.create(h.to_global(p+Vector3.UP*up),h.to_global(p-Vector3.UP*down),h.obstacle_mask)
	var hit=h.motion.space.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y<cos(deg_to_rad(h.slope_degrees)):return null
	return h.to_local(hit.position)+Vector3.UP*.009

static func flat(d:Vector3)->Vector3:
	return Vector3(d.x,0,d.z)

func sample(h,p:Vector3):
	return floor_at(h,p,h.step_height+.014,h.step_height+.023)

func edge(h,p:Vector3,next:Vector3):
	var end=sample(h,Vector3(next.x,p.y,next.z))
	if end==null or absf(end.y-p.y)>h.step_height+.001:return null
	var from=p
	from.y=maxf(p.y,end.y)+h.step_height*.87
	if not h.motion.clear_path(h,from,flat(end-p)):return null
	return end

func start(h,p:Vector3,goal:Vector3):
	cell=clampf(h.motion.radius*1.25,.115,.28)
	destination=goal
	frontier={Vector2i.ZERO:0.}
	cost={Vector2i.ZERO:0.}
	points={Vector2i.ZERO:p}
	parents.clear()
	path.clear()
	expanded=0
	solving=true

func search(h):
	for iteration in 8:
		if frontier.is_empty() or expanded>=384:
			solving=false
			retry=.85
			return
		var key=Vector2i.ZERO
		var best=INF
		for k in frontier:
			if frontier[k]<best:
				key=k
				best=frontier[k]
		frontier.erase(key)
		expanded+=1
		var p:Vector3=points[key]
		if flat(destination-p).length()<cell*1.1:
			var last=edge(h,p,destination)
			if last!=null and absf(last.y-destination.y)<h.step_height+.04:
				path.append(last)
				while key!=Vector2i.ZERO:
					path.push_front(points[key])
					key=parents[key]
				solving=false
				solved+=1
				return
		for step in STEPS:
			var neighbor=key+step
			if cost.get(neighbor,INF)<=cost[key]+cell:continue
			var q=edge(h,p,p+Vector3(step.x,0,step.y)*cell)
			if q==null:continue
			var g:float=cost[key]+cell+absf(p.y-q.y)*1.5
			if g>=cost.get(neighbor,INF):continue
			points[neighbor]=q
			parents[neighbor]=key
			cost[neighbor]=g
			frontier[neighbor]=g+flat(destination-q).length()

func waypoint(h,p:Vector3,goal:Vector3)->Vector3:
	if not checked:
		supported=sample(h,p)!=null
		checked=true
	if not supported:return goal
	retry-=h.step
	var delta=flat(goal-p)
	if delta.length()<.015:return p
	if flat(goal-destination).length()>.38:
		path.clear()
		solving=false
		retry=0.
	if not solving and path.is_empty():
		var near=edge(h,p,p+delta.limit_length(cell*1.6))
		if near!=null:return Vector3(goal.x,p.y,goal.z)
		if retry>0.:return p
		start(h,p,goal)
	if solving:search(h)
	while not path.is_empty() and flat(path[0]-p).length()<.037:path.pop_front()
	if path.is_empty():return p
	return Vector3(path[0].x,p.y,path[0].z)

func settle(h,p:Vector3,next:Vector3)->Vector3:
	if not supported:return next
	var land=edge(h,p,next)
	if land==null:
		path.clear()
		return p
	return land
