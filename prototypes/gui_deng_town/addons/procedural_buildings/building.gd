@tool
extends Node3D

@export_range(1, 9, 2) var bays := 3:
	set(value):
		bays = value
		_schedule()
@export_range(1, 4) var floors := 1:
	set(value):
		floors = value
		_schedule()
@export_range(2.5, 6.0) var bay_width := 3.0:
	set(value):
		bay_width = value
		_schedule()
@export_range(2.7, 5.0) var storey := 3.0:
	set(value):
		storey = value
		_schedule()
@export_range(2.0, 15.0) var depth := 6.0:
	set(value):
		depth = value
		_schedule()
@export var open_door := true:
	set(value):
		open_door = value
		_schedule()
@export var collision := true:
	set(value):
		collision = value
		_schedule()
@export var window_module: PackedScene:
	set(value):
		window_module = value
		_schedule()
@export var timber: Material:
	set(value):
		timber = value
		_schedule()
@export var plaster: Material:
	set(value):
		plaster = value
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

func _box(label: String, p: Vector3, size: Vector3, mat: Material, solid := false) -> void:
	var piece := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	piece.mesh = box
	piece.name = label
	piece.position = p
	_output.add_child(piece, true)
	if solid and collision:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = size
		body.add_child(shape)
		piece.add_child(body)

func _generate() -> void:
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("837660")
	var frame := timber
	var wall := plaster
	if not frame:
		frame = StandardMaterial3D.new()
		frame.albedo_color = Color("583426")
	if not wall:
		wall = StandardMaterial3D.new()
		wall.albedo_color = Color("b8a78d")
	var w := bays * bay_width
	var z := depth / 2.0
	for level in floors:
		var y := level * storey
		_box("Floor", Vector3(0,y-0.08,0), Vector3(w,0.16,depth), frame, true)
		_box("Back", Vector3(0,y+storey/2,-z), Vector3(w,storey,0.14), wall, true)
		for side in [-1,1]:
			_box("End", Vector3(side*w/2,y+storey/2,0), Vector3(0.14,storey,depth), wall, true)
			_box("Beam", Vector3(0,y+storey-0.13,side*z), Vector3(w+0.25,0.26,0.28), frame)
		for i in bays+1:
			var x := i*bay_width-w/2
			_box("Post", Vector3(x,y+storey/2,z), Vector3(0.22,storey,0.24), frame, true)
			if i == bays:
				continue
			x += bay_width/2
			var entrance := level == 0 and i == floori(bays/2.0) and open_door
			var lintel := 2.25 if entrance else 2.1
			_box("Lintel", Vector3(x,y+(storey+lintel)/2,z), Vector3(bay_width,storey-lintel,0.14), wall, true)
			if entrance:
				continue
			_box("Sill", Vector3(x,y+0.45,z), Vector3(bay_width,0.9,0.14), wall, true)
			if window_module:
				var module = window_module.instantiate()
				if module is Node3D:
					module.position = Vector3(x,y+1.5,z)
					_output.add_child(module)
					continue
				module.free()
			_box("Paper", Vector3(x,y+1.5,z), Vector3(bay_width,1.2,0.06), paper, true)
			for bar in range(-3,4):
				_box("Lattice", Vector3(x+bar*bay_width/8,y+1.5,z+0.06), Vector3(0.06,1.2,0.07), frame)
			for h in [0.9,1.2,1.8,2.1]:
				_box("Rail", Vector3(x,y+h,z+0.06), Vector3(bay_width,0.07,0.07), frame)
		for side in [-1,1]:
			for j in 3:
				_box("SidePost", Vector3(side*w/2,y+storey/2,z-j*depth/2), Vector3(0.22,storey,0.22), frame)
			for h in [0.18,storey-0.13]:
				_box("SideRail", Vector3(side*w/2,y+h,0),Vector3(0.2,0.22,depth),frame)
