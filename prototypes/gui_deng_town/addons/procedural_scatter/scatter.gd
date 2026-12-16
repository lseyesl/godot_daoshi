@tool
extends Node3D

@export var meshes: Array[Mesh] = []:
	set(value):
		meshes = value
		_schedule()
@export var area := Vector2(10, 10):
	set(value):
		area = value
		_schedule()
@export_range(0, 5000) var count := 100:
	set(value):
		count = value
		_schedule()
@export_range(0.05, 5.) var spacing := 0.5:
	set(value):
		spacing = value
		_schedule()
@export var seed_value := 23:
	set(value):
		seed_value = value
		_schedule()
@export var scale_range := Vector2(0.7, 1.4):
	set(value):
		scale_range = value
		_schedule()
@export var exclude: Array[Rect2] = []:
	set(value):
		exclude = value
		_schedule()
@export var project_to_ground := false:
	set(value):
		project_to_ground = value
		_schedule()
@export_flags_3d_physics var ground_mask := 1:
	set(value):
		ground_mask = value
		_schedule()
@export_range(0., 89.) var max_slope := 35.0:
	set(value):
		max_slope = value
		_schedule()
@export var align_normal := true:
	set(value):
		align_normal = value
		_schedule()

enum Cover { PEBBLE, MOSS, LEAVES, TILE }
@export var cover: Cover = Cover.PEBBLE:
	set(value):
		cover = value
		_schedule()
@export var avoid_layout := false:
	set(value):
		avoid_layout = value
		_schedule()
@export_range(0.,3.) var clearance := 0.12:
	set(value):
		clearance = value
		_schedule()
@export_range(0.,10.) var edge_band := 0.0:
	set(value):
		edge_band = value
		_schedule()
@export_node_path("Node3D") var growth_field: NodePath:
	set(value):
		growth_field = value
		_schedule()
@export_range(0.,1.) var minimum_growth := 0.18:
	set(value):
		minimum_growth = value
		_schedule()
var _field: Node
@export var mid_poly := false:
	set(value):
		mid_poly = value
		_schedule()

var _output: Node3D
var _pending := false

func _enter_tree() -> void:
	set_notify_transform(true)
	get_parent().child_order_changed.connect(_schedule)
	_schedule()

func _connect_field() -> void:
	_disconnect_field()
	if growth_field.is_empty():
		return
	var source := get_node_or_null(growth_field)
	if source and source.has_signal("baked") and source.has_method("sample_world"):
		_field = source
		_field.connect("baked",_schedule)

func _disconnect_field() -> void:
	if is_instance_valid(_field) and _field.is_connected("baked",_schedule):
		_field.disconnect("baked",_schedule)
	_field = null

func _exit_tree() -> void:
	_disconnect_field()
	get_parent().child_order_changed.disconnect(_schedule)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_node_ready():
		_schedule()

func _obstacles() -> Array:
	var obstacles := []
	if avoid_layout and is_inside_tree():
		for node in get_parent().get_children():
			if not node.has_method("scatter_outline"):
				continue
			if node.has_signal("footprint_changed") and not node.is_connected("footprint_changed",_schedule):
				node.connect("footprint_changed",_schedule)
			var poly: PackedVector2Array = node.scatter_outline(self)
			if poly.size() >= 3:
				obstacles.append(poly)
	return obstacles

func _schedule() -> void:
	if is_inside_tree() and not _pending:
		_pending = true
		rebuild.call_deferred()

func rebuild() -> void:
	_pending = false
	if not is_inside_tree():
		return
	if is_instance_valid(_output):
		_output.free()
	_output = Node3D.new()
	add_child(_output, false, Node.INTERNAL_MODE_BACK)
	_generate()

const Placement = preload("placement.gd")

@export_tool_button("Reproject") var reproject = _schedule

func placements() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var grid := {}
	var batches := {}
	for mesh in meshes:
		if mesh:
			batches[mesh] = []
	if batches.is_empty():
		batches[Placement.cover_mesh(cover,mid_poly)] = []
	var obstacles := _obstacles()
	var radii := {}
	for mesh in batches:
		var bounds: AABB = mesh.get_aabb()
		var extent := bounds.position.abs().max(bounds.end.abs())
		radii[mesh] = Vector2(extent.x,extent.z).length()
	var choices := batches.keys()
	var placed := 0
	for attempt in count*12:
		if placed >= count:
			break
		var point := Placement.jitter(rng, Vector2.ZERO, area.abs()/2)
		if exclude.any(func(rect): return rect.abs().has_point(point)):
			continue
		if not Placement.available(grid,point,spacing):
			continue
		var p := Vector3(point.x,0,point.y)
		if is_instance_valid(_field):
			var zone: Color = _field.sample_world(to_global(p))
			if zone.a <= 0 or zone.g < minimum_growth or rng.randf() > minf(1.,zone.g*1.45):
				continue
		var normal := Vector3.UP
		if project_to_ground:
			var world := to_global(p)
			var ray := PhysicsRayQueryParameters3D.create(world+Vector3.UP*50,world-Vector3.UP*50,ground_mask)
			var hit := get_world_3d().direct_space_state.intersect_ray(ray)
			if hit.is_empty() or hit.normal.y < cos(deg_to_rad(max_slope)):
				continue
			p = to_local(hit.position)
			if align_normal:
				normal = (global_basis.transposed()*hit.normal).normalized()
		var size := maxf(0.01,rng.randf_range(scale_range.x,scale_range.y))
		var yaw := rng.randf()*TAU
		var choice = choices[rng.randi_range(0,choices.size()-1)]
		if avoid_layout and not Placement.fits(point,obstacles,clearance+size*radii[choice],edge_band):
			continue
		var cell := Vector2i((point/spacing).floor())
		if not grid.has(cell):
			grid[cell] = []
		grid[cell].append(point)
		var basis := Basis(Quaternion(Vector3.UP,normal))*Basis(Vector3.UP,yaw)
		batches[choice].append(Transform3D(basis.scaled(Vector3.ONE*size),p))
		placed += 1
	return batches

func _generate() -> void:
	_connect_field()
	var batches := placements()
	for mesh in batches:
		var transforms: Array = batches[mesh]
		if transforms.is_empty():
			continue
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = transforms.size()
		for i in transforms.size():
			batch.set_instance_transform(i,transforms[i])
		var view := MultiMeshInstance3D.new()
		view.multimesh = batch
		_output.add_child(view)
