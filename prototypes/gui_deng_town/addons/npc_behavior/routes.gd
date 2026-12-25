extends RefCounted
## Shared world-space graph. Preserve authored elevations on ramps and indoors.
var graph := AStar3D.new()
var spacing := .55
var lane_offset := .27
var project_floor: Callable
var lanes := {}
var projected := {}

func add(point:Vector3, previous := -1, on_ground := false) -> int:
	var key := graph.get_available_point_id()
	graph.add_point(key,point)
	if previous >= 0: connect_points(previous,key,false,on_ground)
	return key

func connect_points(a:int,b:int,lane := false,on_ground := false):
	graph.connect_points(a,b)
	var edge := Vector2i(mini(a,b),maxi(a,b))
	lanes[edge] = lane
	projected[edge] = on_ground

func disconnect_points(a:int,b:int):
	graph.disconnect_points(a,b)
	var edge := Vector2i(mini(a,b),maxi(a,b))
	lanes.erase(edge)
	projected.erase(edge)

# Replan at the next junction, without snapping off an unfinished segment.
# A failed replan leaves the previous route intact.
func plan(s:Dictionary, goal:int) -> bool:
	var source: int = s.node
	var path := []
	for step in s.path:
		path.append(step)
		if step.node >= 0:
			source = step.node
			break
	if not graph.has_point(source) or not graph.has_point(goal) or spacing<=0.:return false
	var route := graph.get_id_path(source,goal)
	if route.is_empty():return false
	for i in range(1,route.size()):
		var a := graph.get_point_position(route[i-1])
		var b := graph.get_point_position(route[i])
		var edge := Vector2i(mini(route[i-1],route[i]),maxi(route[i-1],route[i]))
		var count := maxi(1,ceili(a.distance_to(b)/spacing))
		var side := (b-a).cross(Vector3.UP).normalized()
		for j in range(1,count+1):
			var point := a.lerp(b,float(j)/count)
			if lanes.get(edge,false):
				point += side*lane_offset*minf(1.,minf(point.distance_to(a),point.distance_to(b)))
			if projected.get(edge,false) and project_floor.is_valid():
				point = project_floor.call(point)
			path.append({"pos":point,"toward":route[i],"node":route[i] if j==count else -1})
	s.goal=goal
	s.path=path
	return true
