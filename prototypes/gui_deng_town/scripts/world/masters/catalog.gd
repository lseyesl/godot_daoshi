extends Node3D
## Baked meshes are shared by all groves. The only mutable state on a tree
## is its selected level. Each grove owns its wind parameters.
const DIRECTORY := "res://scripts/world/masters/baked/"
const NAMES := ["pine", "locust", "willow", "ginkgo"]
const DISTANCES := [8., 18., 35.]
const MARGIN := 1.
const INTERVAL := .12

static var _cache := {}
static var _radii := {}

# Measure all levels once per species, including the larger distant brush cards.
static func radius(kind:int)->float:
	if not _radii.has(kind):
		var r2=0.
		for mesh in load_levels(kind):
			for v in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				r2=maxf(r2,v.x*v.x+v.z*v.z)
		_radii[kind]=sqrt(r2)
	return _radii[kind]
var _trees: Array[MeshInstance3D] = []
var _wind := {}
var _strength := .8
var _elapsed := INTERVAL
var distances := DISTANCES
var margin := MARGIN

static func load_levels(kind: int) -> Array[ArrayMesh]:
	if kind < 0 or kind >= NAMES.size():
		push_error("Unknown tree species %d" % kind)
		return []
	if not _cache.has(kind):
		var path: String = DIRECTORY + NAMES[kind] + ".res"
		var levels := read_pack(path)
		if levels.is_empty():return []
		_cache[kind] = levels
	return _cache[kind]

static func read_pack(path:String)->Array[ArrayMesh]:
	var pack := ResourceLoader.load(path)
	if not pack or not pack.has_meta("levels"):
		push_error("Missing tree levels in " + path)
		return []
	var levels: Array[ArrayMesh] = []
	levels.assign(pack.get_meta("levels"))
	if levels.size() != DISTANCES.size()+1 or levels.has(null):
		push_error("Invalid tree levels in " + path)
		return []
	levels.make_read_only()
	return levels

func levels_for(tree:MeshInstance3D)->Array[ArrayMesh]:
	if tree.has_meta("study_levels"):return tree.get_meta("study_levels")
	return _cache[tree.get_meta("master_kind")]

func plant(kind: int, at: Transform3D) -> MeshInstance3D:
	var levels := load_levels(kind)
	if levels.is_empty(): return null
	var tree := MeshInstance3D.new()
	tree.transform = at
	add_child(tree)
	track(tree,kind)
	return tree

# Keep authored parents, collision bodies and local rotations intact.
func track(tree:MeshInstance3D,kind:int):
	var levels:Array[ArrayMesh]=tree.get_meta("study_levels") if tree.has_meta("study_levels") else load_levels(kind)
	_trees.append(tree)
	tree.set_meta("master_kind",kind)
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var level := _select(_distance(tree, camera.global_position), -1) if camera else 3
	_show_level(tree, levels[level], level)

func _distance(tree: MeshInstance3D, eye: Vector3) -> float:
	return eye.distance_to(tree.global_position)

func _select(distance: float, previous: int) -> int:
	# Start in the current band. A cut can cross multiple boundaries, but
	# small camera movements normally need only the two adjacent checks.
	var level := maxi(0, previous)
	while level > 0 and distance < distances[level-1]:
		level -= 1
	var extra := margin if previous >= 0 else 0.
	while level < distances.size() and distance >= distances[level]+extra:
		level += 1
	return level

func _show_level(tree: MeshInstance3D, mesh: ArrayMesh, level: int):
	tree.mesh = mesh
	tree.set_meta("level", level)
	for i in mesh.get_surface_count():
		var source := mesh.surface_get_material(i) as ShaderMaterial
		if not source:
			tree.set_surface_override_material(i, null)
			continue
		if not _wind.has(source):
			var material := source.duplicate() as ShaderMaterial
			material.set_shader_parameter("wind_strength", _strength)
			_wind[source] = material
		tree.set_surface_override_material(i, _wind[source])

func strength(value: float):
	_strength = clampf(value, 0., 2.)
	for material in _wind.values():
		material.set_shader_parameter("wind_strength", _strength)

func update_view(eye: Vector3):
	for i in range(_trees.size()-1, -1, -1):
		var tree := _trees[i]
		if not is_instance_valid(tree) or not tree.is_inside_tree():
			_trees.remove_at(i)
			continue
		var previous: int = tree.get_meta("level")
		var level := _select(_distance(tree, eye), previous)
		if level != previous:
			_show_level(tree, levels_for(tree)[level], level)

func _process(delta: float):
	_elapsed += delta
	if _elapsed < INTERVAL: return
	_elapsed = 0.
	var camera := get_viewport().get_camera_3d()
	if camera: update_view(camera.global_position)
