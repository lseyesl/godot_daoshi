@tool
extends Node3D

@export_range(2., 54.) var span := 9.0:
	set(value):
		span = value
		_schedule()
@export_range(2., 15.) var depth := 6.0:
	set(value):
		depth = value
		_schedule()
@export_range(0.2, 2.) var overhang := 0.65:
	set(value):
		overhang = value
		_schedule()
@export_range(0.6, 5.) var rise := 1.8:
	set(value):
		rise = value
		_schedule()
@export_range(0., 1.) var sweep := 0.38:
	set(value):
		sweep = value
		_schedule()
@export_range(0., 0.6) var damage := 0.08:
	set(value):
		damage = value
		_schedule()
@export var seed_value := 13:
	set(value):
		seed_value = value
		_schedule()
@export var close_gables := true:
	set(value):
		close_gables = value
		_schedule()
@export var tiles: Material:
	set(value):
		tiles = value
		_schedule()
@export var wood: Material:
	set(value):
		wood = value
		_schedule()

var _output: Node3D
var _pending := false

func _ready() -> void:
	_schedule()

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

func _batch(parts: Array, mat: Material, tint: Color) -> void:
	if parts.is_empty():
		return
	var mesh := BoxMesh.new()
	if not mat:
		mat = StandardMaterial3D.new()
		mat.albedo_color = tint
	mesh.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = parts.size()
	for i in parts.size():
		batch.set_instance_transform(i, parts[i])
	var view := MultiMeshInstance3D.new()
	view.multimesh = batch
	_output.add_child(view)

func _height(t: float) -> float:
	return rise*(1.0-t)*(1.0-sweep*t)

func _generate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := span + 2*overhang
	var run := depth/2 + overhang
	var rows := ceili(run/0.34)
	var columns := ceili(w/0.32)
	var boards := []
	var gables := []
	var caps := []
	var brackets := []
	caps.append(Transform3D(Basis.from_scale(Vector3(w+0.36,0.25,0.28)),Vector3.UP*(rise+0.1)))
	for side in [-1,1]:
		for row in rows:
			var t := float(row)/rows
			var a := Vector3(0,_height(t),side*run*t)
			t += 1.0/rows
			var b := Vector3(0,_height(t),side*run*t)
			var axis := Basis(Vector3.RIGHT, -side*atan2(b.y-a.y,run/rows))
			var length := a.distance_to(b)
			boards.append(Transform3D(axis.scaled_local(Vector3(w,0.09,length+0.04)),(a+b)/2))
			for col in columns:
				if rng.randf() < damage:
					continue
				var p := (a+b)/2 + Vector3.RIGHT*w*((col+0.5)/columns-0.5)
				caps.append(Transform3D(axis.scaled_local(Vector3(w/columns-0.018,0.09,length+0.05)),p+axis.y*0.075))
				caps.append(Transform3D(axis.scaled_local(Vector3(0.075,0.09,length+0.04)),p+axis.y*0.13+Vector3.RIGHT*w/columns/2))
		if close_gables:
			# Thin overlapping boards follow the same pitch as both tile fields.
			var strips := ceili(depth/0.12)
			for j in strips:
				var z := depth*((j+0.5)/strips-0.5)
				var h := _height(absf(z)/run)
				gables.append(Transform3D(Basis.from_scale(Vector3(0.14,h+0.04,depth/strips+0.002)),Vector3(side*span/2,h/2,z)))
		var bays := ceili(span/3.0)
		for i in bays+1:
			var p := Vector3(span*(float(i)/bays-0.5),-0.12,side*depth/2)
			brackets.append(Transform3D(Basis.from_scale(Vector3(0.72,0.15,0.24)),p))
			brackets.append(Transform3D(Basis.from_scale(Vector3(0.2,0.18,overhang*1.7)),p+Vector3.UP*0.13))
			brackets.append(Transform3D(Basis.from_scale(Vector3(0.46,0.13,0.46)),p-Vector3.UP*0.12))
	_batch(boards,wood,Color("422e26"))
	_batch(brackets,wood,Color("794633"))
	_batch(caps,tiles,Color("434955"))
	_batch(gables,wood,Color("543931"))
