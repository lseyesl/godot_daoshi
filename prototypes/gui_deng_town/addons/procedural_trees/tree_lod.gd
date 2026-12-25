extends Node
## Register tagged detailed MeshInstances or a dedicated, single-instance MultiMesh.
## Only arrays go to the worker. Rendering resources stay on the main thread.
const Paint = preload("paint_profile.gd")
enum Level { CLOSE, MIDDLE, FAR }
@export var close_range := 15.
@export var middle_range := 36.
@export var margin := 2.
var profile := Paint.new()
var entries := []
var gust := .8
var task := -1
var pending := {}
var builds := 0
var _elapsed := 0.

class Bake extends RefCounted:
	var body:Array
	var edges:Array
	func run(data:Array, bounds:AABB, radius:float, kind:int, density:float, scale:float):
		body = preload("canopy_field.gd").compute(data,bounds,radius)
		edges = preload("leaf_edges.gd").compute(body,kind,density,scale)

var job:Bake

func register(node:GeometryInstance3D, kind:int, low:Mesh = null):
	var multi := node is MultiMeshInstance3D
	if multi and (not node.multimesh or node.multimesh.instance_count!=1): return
	if not multi and not node is MeshInstance3D: return
	var holder = node.multimesh if multi else node
	var raw:Mesh = holder.mesh
	if not raw or raw.get_surface_count()!=1 or raw.surface_get_array_index_len(0)>0 or not (raw.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV2): return
	var pos := node.global_position
	if multi: pos = node.to_global(holder.get_instance_transform(0).origin)
	entries.append({"node":node,"holder":holder,"kind":kind,"pos":pos,"raw":raw,
		"original":node.material_override,"levels":[null,null,low if low else raw],"level":-1})

func strength(value:float):
	gust = value
	for item in entries:
		if item.levels[0]: Paint.wind(item.levels[0],gust)

func select(distance:float, previous:int) -> int:
	var near_limit := close_range + (margin if previous==Level.CLOSE else 0.)
	var far_limit := middle_range + (margin if previous in [Level.MIDDLE,Level.CLOSE] else 0.)
	if distance<near_limit: return Level.CLOSE
	return Level.MIDDLE if distance<far_limit else Level.FAR

func _process(delta):
	_elapsed += delta
	# A pending bake only requires polling, not rescanning the entire grove.
	if _elapsed<.16 and (task<0 or not WorkerThreadPool.is_task_completed(task)): return
	_elapsed = 0.
	var camera := get_viewport().get_camera_3d()
	if camera: update_view(camera.global_position)

func update_view(eye:Vector3):
	if task>=0 and WorkerThreadPool.is_task_completed(task):
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1
		var high := profile.assemble(job.body,job.edges,pending.kind)
		var medium := high
		if high.get_surface_count()>1:
			medium = ArrayMesh.new()
			medium.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,job.body)
			medium.surface_set_material(0,high.surface_get_material(0))
			medium.custom_aabb = high.custom_aabb
		Paint.wind(high,gust)
		pending.levels[0] = high
		pending.levels[1] = medium
		job = null
		pending = {}
		builds += 1
	var closest := INF
	var next := {}
	for item in entries:
		if not is_instance_valid(item.node): continue
		var distance := eye.distance_to(item.pos)
		var wanted := select(distance,item.level)
		if not item.levels[wanted]:
			if distance<closest:
				closest = distance
				next = item
			# Show original detail while warming the cache.
			if item.level==Level.FAR:
				item.holder.mesh = item.raw
				item.level = -1
			continue
		if item.level==wanted: continue
		item.node.material_override = item.original if wanted==Level.FAR else null
		item.holder.mesh = item.levels[wanted]
		item.level = wanted
	if task<0 and not next.is_empty():
		job = Bake.new()
		pending = next
		var raw:Mesh = next.raw
		task = WorkerThreadPool.add_task(job.run.bind(raw.surface_get_arrays(0),raw.get_aabb(),
			profile.cluster_radius,next.kind,profile.edge_density,profile.edge_scale))

func _exit_tree():
	if task>=0:
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1
	for item in entries:
		if is_instance_valid(item.node):
			item.holder.mesh = item.raw
			item.node.material_override = item.original
	entries.clear()
