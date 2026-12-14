@tool
extends Node3D
const GROVE = preload("grove.gd")
var _grove := GROVE.new()
var _dirty := true
## Local anchors for adding colliders or gameplay markers after a rebuild.
var tree_positions := PackedVector3Array()

@export var area_size := Vector2(30,30):
	set(value):
		area_size = value.abs()
		_dirty = true
## Sampling attempts per 100 square metres, before slope and spacing filters.
@export_range(0,40,.1) var density := 4.0:
	set(value):
		density = value
		_dirty = true
@export_range(0,10,.1) var min_spacing := 2.6:
	set(value):
		min_spacing = value
		_dirty = true
## X pine, Y dead locust, Z willow, W ginkgo. All zero clears the forest.
@export var weights := Vector4(7,2,0,1):
	set(value):
		weights = value
		_dirty = true
@export var tree_seed := 460:
	set(value):
		tree_seed = value
		_dirty = true
@export var colour_seed := 212:
	set(value):
		colour_seed = value
		_dirty = true
@export var distant := false:
	set(value):
		distant = value
		_dirty = true
@export_group("Terrain")
@export var snap_to_ground := false:
	set(value):
		snap_to_ground = value
		_dirty = true
@export_flags_3d_physics var ground_mask := 1:
	set(value):
		ground_mask = value
		_dirty = true
@export_range(0,90,1) var max_slope := 36.0:
	set(value):
		max_slope = value
		_dirty = true
@export_tool_button("Replant") var replant = request_rebuild

func _ready() -> void:
	set_notify_transform(true)
	request_rebuild()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and snap_to_ground:
		request_rebuild()

func request_rebuild() -> void:
	_dirty = true

func _physics_process(_delta: float) -> void:
	if not _dirty:
		return
	_dirty = false
	var points := PackedVector3Array()
	var cells := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = tree_seed
	var count := clampi(roundi(area_size.x*area_size.y*density*.01),0,10000)
	var space := get_world_3d().direct_space_state
	for i in count:
		var xz := (Vector2(rng.randf(),rng.randf())-Vector2(.5,.5))*area_size
		var cell := Vector2i((xz/maxf(min_spacing,.01)).floor())
		if min_spacing > 0 and _crowded(cells,cell,xz):
			continue
		var pos := Vector3(xz.x,0,xz.y)
		if snap_to_ground:
			var origin := to_global(pos)
			var ray := PhysicsRayQueryParameters3D.create(origin+Vector3.UP*64,origin-Vector3.UP*64,ground_mask)
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or hit.normal.y < cos(deg_to_rad(max_slope)):
				continue
			pos = to_local(hit.position)
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(xz)
		points.append(pos)
	tree_positions = points if weights.max(Vector4.ZERO) != Vector4.ZERO else PackedVector3Array()
	_grove.draw(self,points,weights,tree_seed,colour_seed,distant)

func _crowded(cells: Dictionary, cell: Vector2i, point: Vector2) -> bool:
	for x in range(-1,2):
		for y in range(-1,2):
			for other: Vector2 in cells.get(cell+Vector2i(x,y),[]):
				if point.distance_squared_to(other) < min_spacing*min_spacing:
					return true
	return false
