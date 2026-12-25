extends RefCounted
## Tick from the host's physics callback. No dependency on scenes, animation
## players or save data. The host owns the clock, obstacles and access policy.
const Routes = preload("routes.gd")
const Schedule = preload("schedule.gd")
var routes: Routes
var idle := "idle"
var walk := "walk"
var clearance := .68
var turn_speed := 4.
var sit_duration := .95
var allow_step: Callable
var arrived: Callable

func _init(network: Routes):
	routes = network

func create(schedule: Schedule, activities: Dictionary, speed:float) -> Dictionary:
	if not schedule.valid() or not is_finite(speed) or speed<=0.:return {}
	for key in schedule.stops:
		if not activities.has(key) or not routes.graph.has_point(activities[key].get("node",-1)):return {}
	var s := {"schedule":schedule,"activities":activities,"pace":speed}
	reset(s)
	return s

func reset(s:Dictionary):
	s.merge({"node":-1,"goal":-1,"path":[],"pos":Vector3.ZERO,"yaw":0.,
		"clip":idle,"wait":0.,"sitting":0.,"beat":0,"waking":0.,"activity":""},true)

func start(s:Dictionary, key:String, yaw:float, delay:=0.):
	reset(s)
	s.node = s.activities[key].node
	s.goal = s.node
	s.pos = routes.graph.get_point_position(s.node)
	s.yaw = yaw
	s.waking = delay
	begin_activity(s,key)

func begin_activity(s,key):
	s.activity = key
	s.clip = idle
	s.beat = 0
	var task = s.activities[key]
	s.wait = task.get("initial_wait",task.get("interval",0.))

func turn(s, point:Vector3, delta:float):
	var diff:Vector3 = point-s.pos
	if diff.x!=0. or diff.z!=0.:
		s.yaw = rotate_toward(s.yaw,atan2(diff.x,diff.z),delta*turn_speed)

func advance(s:Dictionary, hour:float, delta:float, obstacle:=Vector3.INF, paused:=false):
	if s.node<0:return
	s.waking = maxf(0.,s.waking-delta)
	var key:String = s.activity if s.waking>0. else s.schedule.at(hour)
	if key.is_empty():return
	var task = s.activities[key]
	if s.goal!=task.node and not routes.plan(s,task.node):
		s.clip = idle
		return
	if paused:
		s.clip = idle
		if obstacle.is_finite():turn(s,obstacle,delta)
		return
	if not s.path.is_empty():
		if s.sitting>0.:
			s.sitting = move_toward(s.sitting,0.,delta/sit_duration)
			return
		var step = s.path[0]
		if allow_step.is_valid() and not allow_step.call(s,step):
			s.clip = idle
			return
		var next:Vector3 = s.pos.move_toward(step.pos,delta*s.pace)
		var distance := next.distance_squared_to(obstacle)
		if distance<clearance*clearance and distance<s.pos.distance_squared_to(obstacle):
			s.clip = idle
			turn(s,obstacle,delta)
			return
		s.clip = walk
		turn(s,step.pos,delta)
		s.pos = next
		if next.is_equal_approx(step.pos):
			s.path.pop_front()
			if step.node>=0:
				s.node = step.node
				if arrived.is_valid():arrived.call(s)
			if s.path.is_empty():begin_activity(s,key)
		return
	if s.activity!=key:begin_activity(s,key)
	if task.has("focus") and (s.beat>0 or not task.has("yaw")):
		turn(s,task.focus,delta)
	elif task.has("yaw"):
		s.yaw = rotate_toward(s.yaw,task.yaw,delta*task.get("turn_speed",turn_speed))
	if task.has("sit"):
		s.sitting = move_toward(s.sitting,1.,delta/sit_duration)
		s.clip = task.sit
		return
	if not task.has("sequence"):return
	s.wait -= delta
	if s.wait>0.:return
	if s.beat<task.sequence.size():
		s.clip = task.sequence[s.beat]
		s.beat += 1
		s.wait = task.get("duration",2.)
	else:
		s.clip = idle
		s.beat = 0
		s.wait = task.get("interval",0.)
