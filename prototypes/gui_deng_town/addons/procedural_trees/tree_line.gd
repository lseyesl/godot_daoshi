@tool
extends Path3D
const GROVE = preload("grove.gd")
var _grove := GROVE.new()
var _dirty := true
## Local anchors for adding colliders or gameplay markers after a rebuild.
var tree_positions := PackedVector3Array()

@export_range(.5,30,.1) var spacing := 5.0:
	set(value):
		spacing = maxf(value,.5)
		_dirty = true
@export_enum("Both", "Left", "Right", "Centre") var side := 0:
	set(value):
		side = value
		_dirty = true
@export_range(0,20,.1) var setback := 3.5:
	set(value):
		setback = value
		_dirty = true
@export_range(0,.45,.01) var jitter := .15:
	set(value):
		jitter = value
		_dirty = true
## X pine, Y dead locust, Z willow, W ginkgo.
@export var weights := Vector4(6,1,2,1):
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

func _ready() -> void:
	curve_changed.connect(_queue)
	if not curve:
		curve = Curve3D.new()
		curve.add_point(Vector3(0,0,10))
		curve.add_point(Vector3(0,0,-10))
	_queue()

func _queue() -> void:
	_dirty = true

func _process(_delta: float) -> void:
	if not _dirty:
		return
	_dirty = false
	var points := PackedVector3Array()
	if curve and curve.point_count >= 2:
		var rng := RandomNumberGenerator.new()
		rng.seed = tree_seed
		var length := curve.get_baked_length()
		var lanes: Array = [[-1,1],[-1],[1],[0]][side] if setback > 0 else [0]
		for i in mini(5000,floori(length/spacing)):
			for lane: int in lanes:
				var s := (i+.5+rng.randf_range(-jitter,jitter))*spacing
				var direction := curve.sample_baked(minf(length,s+.1))-curve.sample_baked(maxf(0,s-.1))
				var right := direction.cross(Vector3.UP).normalized()
				points.append(curve.sample_baked(s)+right*lane*setback)
	tree_positions = points if weights.max(Vector4.ZERO) != Vector4.ZERO else PackedVector3Array()
	_grove.draw(self,points,weights,tree_seed,colour_seed,distant)
