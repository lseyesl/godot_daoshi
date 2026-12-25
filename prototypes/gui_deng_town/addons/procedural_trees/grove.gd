@tool
extends RefCounted
## Own only the transient drawing nodes. Never remove user-authored children.
const TREE = preload("tree_generator.gd")
var drawings: Array[MultiMeshInstance3D] = []
var _meshes := {}
var _key: Array = []

func draw(parent: Node3D, positions: PackedVector3Array, weights: Vector4,
		tree_seed: int, colour_seed: int, distant: bool) -> void:
	for drawing in drawings:
		if is_instance_valid(drawing):
			drawing.free()
	drawings.clear()
	var key := [tree_seed, colour_seed, distant]
	if key != _key:
		_meshes.clear()
		_key = key
	weights = weights.max(Vector4.ZERO)
	var total := weights.dot(Vector4.ONE)
	if total <= 0:
		return
	var buckets := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([tree_seed,"appearance"])
	for p in positions:
		var pick := rng.randf()*total
		var species := 0
		while species < 3 and pick >= weights[species]:
			pick -= weights[species]
			species += 1
		var variant := species*6 + rng.randi_range(0,5)
		if not buckets.has(variant):
			buckets[variant] = []
		var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.83,1.22))
		buckets[variant].append(Transform3D(basis,p))
	for id: int in buckets:
		if not _meshes.has(id):
			_meshes[id] = TREE.new().build(floori(id/6.0),hash([tree_seed,id]),colour_seed,distant)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = _meshes[id]
		multi.instance_count = buckets[id].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i,buckets[id][i])
		var drawing := MultiMeshInstance3D.new()
		drawing.multimesh = multi
		parent.add_child(drawing,false,Node.INTERNAL_MODE_BACK)
		drawings.append(drawing)
