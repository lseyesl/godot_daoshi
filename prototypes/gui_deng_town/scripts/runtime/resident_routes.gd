extends "res://addons/npc_behavior/routes.gd"
const Schedule = preload("res://addons/npc_behavior/schedule.gd")
## The same junctions as the traversable terrace streets. A stop is a leaf off a
## road, never a shortcut through a house. Point coordinates are at foot level.
const Plan = preload("res://terrain/plan.gd")
const Field = preload("res://terrain/terraces.gd")
const Timber = preload("res://scenes/parts/joinery/timber.gd")
const Furniture = preload("res://scenes/interiors/furniture_kit.gd")
# Frontage junction, two stops (junction, workplace), appearance, return and pace.
# Hours past midnight continue from 24 until the morning bell at 30.
const ROUNDS = {
	"scholar": [Vector2(-4.2,-33.65), [Vector2(-13,-31),Vector2(-12.4,-30.5)],
		[Vector2(-3,-26),Vector2(-3.72,-26.25)],18.35,27.45,1.16],
	"physician": [Vector2(-22,-8), [Vector2(-34,-14),Vector2(-33.3,-14.4)],
		[Vector2(-30,1),Vector2(-30.75,.86)],18.7,27.3,1.32],
	"butcher": [Vector2(-30,1), [Vector2(-23,6),Vector2(-23.2,5.28)],
		[Vector2(-13,3),Vector2(-13.45,2.24)],19.05,27.15,1.24],
	"elder": [Vector2(-30,1), [Vector2(-28,-9),Vector2(-27.4,-9.5)],
		[Vector2(-23,6),Vector2(-22.85,6.79)],19.4,27.25,.82],
	"trader": [Vector2(29,2), [Vector2(14,-17),Vector2(14.69,-17.32)],
		[Vector2(20,-13),Vector2(20.1,-13.75)],19.75,27.0,1.34],
	"embroiderer": [Vector2(-28,-9), [Vector2(-21,-24),Vector2(-20.65,-23.32)],
		[Vector2(-22,-8),Vector2(-21.41,-8.44)],20.1,27.6,1.12],
}
var junctions := {}
var ground := {}
var space: PhysicsDirectSpaceState3D
var exclude: Array[RID]
var stool_mesh: Mesh

func _init(town):
	project_floor = floor_point
	space = town.get_world_3d().direct_space_state
	exclude = [town.player.get_rid()]
	for road in Plan.ROADS:
		var prev := -1
		for pair in road[2]:
			var key := Vector2(pair[0],pair[1])
			if not junctions.has(key):
				junctions[key] = add(Vector3(key.x,Field.street(key.x,key.y),key.y))
			var point: int = junctions[key]
			if prev >= 0: connect_points(prev,point,true,true)
			prev = point

	# Wider corner radii around the market frontage and the mill's projecting eaves.
	bend(Vector2(-2,-34), Vector2(-9,-36), Vector2(-4.2,-33.65))
	bend(Vector2(30,-5), Vector2(23,-7), Vector2(28,-4.8))

func bend(a,b,corner):
	disconnect_points(junctions[a],junctions[b])
	var point = add(Vector3(corner.x,Field.street(corner.x,corner.y),corner.y))
	junctions[corner] = point
	connect_points(junctions[a],point,true,true)
	connect_points(point,junctions[b],true,true)

func floor_point(p: Vector3) -> Vector3:
	var key := Vector2(p.x,p.z)
	if ground.has(key):return ground[key]
	var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*.55,p-Vector3.UP*1.1,1,exclude)
	var hit := space.intersect_ray(ray)
	if not hit.is_empty():p.y = hit.position.y
	ground[key] = p
	return p

func furnish(h,seat):
	if not stool_mesh:
		var m=Timber.new()
		Furniture.new(m,"meal",0).stool(Vector3.ZERO,.43,.4)
		stool_mesh=m.finish()
	var stool=MeshInstance3D.new()
	stool.mesh=stool_mesh
	stool.name="ResidentSeat"
	h.add_child(stool)
	stool.position=seat
	stool.visibility_range_end=15.

func address(id,h,job,focus,behavior):
	var r = ROUNDS[id]
	var stops := []
	for pair in [r[1],r[2]]:
		var p: Vector2 = pair[1]
		stops.append(add(Vector3(p.x,Field.street(p.x,p.y),p.y),junctions[pair[0]],true))
	var approach: int = junctions[r[0]]
	var outside = add(h.to_global(Vector3(h.entry,.18-h.rise,-1.18)),approach,true)
	var ramp = add(h.to_global(Vector3(h.entry,.18-h.rise,-h.approach_length)),outside)
	var sill = add(h.to_global(Vector3(h.entry,.18,0)),ramp)
	var inner = add(h.to_global(Vector3(h.entry,.18,1.26)),sill)
	var work = add(h.to_global(Vector3(h.entry,.18,minf(h.depth-.98,2.28))),inner)
	var seat := Vector3(-.23,.18,minf(h.depth-.83,3.12))
	var bed = add(h.to_global(seat),work)
	furnish(h,seat)
	# The clock and landmark meanings belong to the town, not the plugin.
	var schedule = Schedule.new()
	schedule.rollover = 6.
	schedule.hours = PackedFloat64Array([r[3],r[3]+.4,22.5,r[4],29.5])
	schedule.stops = PackedStringArray(["work","rounds","haunt","work","seat"])
	var yaw = h.global_rotation.y+PI
	var tasks = {
		"work":{"node":work,"focus":h.to_global(Vector3(-.9,.18,h.depth-.85)),
			"sequence":[job.gesture],"interval":job.wait},
		"rounds":{"node":stops[0],"yaw":yaw+job.yaw,"turn_speed":2.,
			"sequence":[job.gesture],"interval":job.wait},
		"haunt":{"node":stops[1],"yaw":yaw+job.yaw,"turn_speed":2.,"focus":focus,
			"sequence":job.ritual,"initial_wait":.65,"interval":job.wait*.35},
		"seat":{"node":bed,"yaw":yaw,"sit":"Sit"}
	}
	var s = behavior.create(schedule,tasks,r[5])
	assert(not s.is_empty(),id)
	s.merge({"home":h,"outside":outside,"ramp":ramp,"sill":sill,"inner":inner,
		"crossing":false,"close":false})
	for key in tasks:s[key]=tasks[key].node
	return s
