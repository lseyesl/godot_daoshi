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

enum Style { HOUSE, INN, SHOP, SHRINE, TEMPLE }
@export var style: Style = Style.HOUSE:
	set(value):
		style = value
		_schedule()
@export_tool_button("Apply dimensions") var apply_dimensions = apply_preset
@export var exterior_only := false:
	set(value):
		exterior_only = value
		_schedule()
@export var partitions := true:
	set(value):
		partitions = value
		_schedule()
@export_range(0., 1.) var decay := 0.0:
	set(value):
		decay = value
		_schedule()
@export var seed_value := 41:
	set(value):
		seed_value = value
		_schedule()

func apply_preset() -> void:
	var preset: Array = [[3,1,3.,3.,6.],[3,2,3.4,3.2,8.],[3,1,2.8,3.,5.],[5,1,3.,3.6,8.],[5,1,3.6,4.2,10.]][style]
	bays = preset[0]
	floors = preset[1]
	bay_width = preset[2]
	storey = preset[3]
	depth = preset[4]

func stair_run() -> float:
	return minf(depth-2.6,storey*1.52)

func has_stairs() -> bool:
	return not exterior_only and floors > 1 and bays*bay_width >= 4.5 and stair_run() >= storey*1.08

func _get_configuration_warnings() -> PackedStringArray:
	if floors > 1 and not exterior_only and not has_stairs():
		return ["No stair clearance. Increase depth to 2.6 + 1.08 × storey and width to 4.5 m or more."]
	return []

@export var batch_geometry := true:
	set(value):
		batch_geometry = value
		_schedule()

var _boxes := []
@export var mid_poly := false:
	set(value):
		mid_poly = value
		_schedule()

@export var stone_base: Material:
	set(value):
		stone_base = value
		_schedule()

@export_group("Timber facade")
@export var crafted_facade := false:
	set(value):
		crafted_facade = value
		_schedule()

enum Lattice { AUTO, STRAIGHT, DIAMOND, RETURN_PATTERN, SHUTTER }
enum DoorStyle { AUTO, PLANK, GLAZED, STUDDED }
@export var lattice: Lattice = Lattice.AUTO:
	set(value):
		lattice = value
		_schedule()
@export var door_style: DoorStyle = DoorStyle.AUTO:
	set(value):
		door_style = value
		_schedule()
@export var trim: Material:
	set(value):
		trim = value
		_schedule()
@export var window_paper: Material:
	set(value):
		window_paper = value
		_schedule()

var _details := {}
@export var household_details := false:
	set(value):
		household_details = value
		_schedule()
@export_range(0.,1.) var weathering := 0.:
	set(value):
		weathering = value
		_schedule()

func _aged(source:Material) -> Material:
	if not source or weathering<=0.:
		return source
	if source is StandardMaterial3D:
		var aged:StandardMaterial3D = source.duplicate()
		aged.albedo_color=source.albedo_color.lerp(Color("77624c"),weathering*.61)
		aged.roughness=lerpf(source.roughness,.97,weathering)
		return aged
	if source is ShaderMaterial and source.shader:
		var supports_weathering:=false
		for uniform in source.shader.get_shader_uniform_list():
			if uniform.name=="wood_weathering":
				supports_weathering=true
				break
		if not supports_weathering:
			return source
		var aged:ShaderMaterial = source.duplicate()
		aged.set_shader_parameter("wood_weathering",weathering)
		return aged
	return source
var _output: Node3D
var _pending := false

signal footprint_changed

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_node_ready():
		footprint_changed.emit()

func _ready() -> void:
	set_notify_transform(true)
	_schedule()

func _schedule() -> void:
	if is_inside_tree() and not _pending:
		_pending = true
		rebuild.call_deferred()

func rebuild() -> void:
	footprint_changed.emit()
	_pending = false
	if not is_inside_tree():
		return
	if is_instance_valid(_output):
		_output.free()
	_output = Node3D.new()
	add_child(_output, false, Node.INTERNAL_MODE_BACK)
	_boxes.clear()
	_details.clear()
	_generate()
	if batch_geometry:
		_batch()
	_details.clear()
	_boxes.clear()
	if Engine.is_editor_hint():
		update_configuration_warnings()
	for child in get_children():
		if child.has_method("fit_building"):
			fit_roof(child)

func fit_roof(child: Node3D) -> void:
	child.fit_building(bays*bay_width,depth,floors*storey,decay,seed_value)

func _box(label: String, p: Vector3, size: Vector3, mat: Material, solid := false) -> void:
	var piece := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	piece.mesh = box
	piece.name = label
	piece.position = p
	_output.add_child(piece, true)
	_boxes.append(piece)
	if solid and collision:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = size
		body.add_child(shape)
		piece.add_child(body)

func _detail(label:String,tr:Transform3D,size:Vector3,mat:Material):
	if batch_geometry:
		if not _details.has(mat): _details[mat]=[]
		_details[mat].append(tr.scaled_local(size))
	else:
		_box(label,tr.origin,size,mat)
		_boxes.back().transform=tr

func _generate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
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
	frame = _aged(frame)
	var facade = preload("facade.gd").new(self,frame) if crafted_facade or household_details else null
	var plinth := stone_base
	if mid_poly and not plinth:
		plinth = StandardMaterial3D.new()
		plinth.albedo_color = Color("615f54")
	var w := bays * bay_width
	var z := depth / 2.0
	for level in floors:
		var y := level * storey
		if household_details and level==0: facade.household(w,z)
		if crafted_facade: facade.framing(w,y,z)
		if not exterior_only:
			_interior(level,w,y,frame,wall)
		if style == Style.INN or style == Style.SHOP:
			_canopy(w,z,y,frame)
		if style >= Style.SHRINE:
			for post in bays+1:
				var x := post*bay_width-w/2
				_box("Pillar",Vector3(x,y+storey/2,z+0.58),Vector3(0.32,storey,0.32),frame,true)
				_box("Foot",Vector3(x,y+0.18,z+0.58),Vector3(0.54,0.36,0.54),wall)
			_box("Portico",Vector3(0,y+storey-0.18,z+0.58),Vector3(w+0.7,0.36,0.42),frame)
		_box("Back", Vector3(0,y+storey/2,-z), Vector3(w,storey,0.14), wall, true)
		for side in [-1,1]:
			_box("End", Vector3(side*w/2,y+storey/2,0), Vector3(0.14,storey,depth), wall, true)
			_box("Beam", Vector3(0,y+storey-0.13,side*z), Vector3(w+0.25,0.26,0.28), frame)
		for i in bays+1:
			var x := i*bay_width-w/2
			_box("Post", Vector3(x,y+storey/2,z), Vector3(0.22,storey,0.24), frame, true)
			if mid_poly:
				var pillar := Vector3(x,y,z)
				if level == 0:
					for j in 3:
						var width := .39-.054*j
						_box("StoneFoot",pillar+Vector3.UP*(.06+.12*j),Vector3(width,.119,width),plinth)
				for h in [.38,storey-.48]:
					_box("Collar",pillar+Vector3.UP*h,Vector3(.272,.085,.286),frame)
				for j in 2:
					_box("Corbel",pillar+Vector3(0,storey-.37+j*.118,.096+j*.067),
						Vector3(.34+j*.21,.116,.26+j*.12),frame)
			if i == bays:
				continue
			x += bay_width/2
			var entrance := level == 0 and i == floori(bays/2.0) and open_door and not exterior_only
			var has_gate:bool = crafted_facade and level==0 and i==floori(bays/2.) and (entrance or exterior_only or not window_module)
			var lintel := 2.25 if entrance or has_gate else 2.1
			_box("Lintel", Vector3(x,y+(storey+lintel)/2,z), Vector3(bay_width,storey-lintel,0.14), wall, true)
			if mid_poly:
				_box("DripRail",Vector3(x,y+lintel+.072,z+.107),Vector3(bay_width-.22,.115,.147),frame)
				if not entrance and not window_module and not has_gate:
					_box("Apron",Vector3(x,y+.79,z+.11),Vector3(bay_width-.22,.095,.12),frame)
			if has_gate:
				facade.doorway(Vector3(x,y,z),entrance)
				if not entrance:
					_box("Closed",Vector3(x,y+1.125,z-.011),Vector3(bay_width-.22,2.25,.107),frame,true)
				continue
			if entrance:
				continue
			_box("Sill", Vector3(x,y+0.45,z), Vector3(bay_width,0.9,0.14), wall, true)
			if exterior_only and i == floori(bays/2.0) and level == 0:
				_box("Closed", Vector3(x,y+1.06,z+0.1), Vector3(bay_width-0.2,2.12,0.16),frame,true)
				continue
			if window_module:
				var module = window_module.instantiate()
				if module is Node3D:
					module.position = Vector3(x,y+1.5,z)
					_output.add_child(module)
					continue
				module.free()
			if crafted_facade:
				facade.fenestration(Vector3(x,y+1.5,z),i,level)
				if collision:
					var pane:=StaticBody3D.new()
					var hit:=CollisionShape3D.new()
					var glass:=BoxShape3D.new()
					glass.size=Vector3(bay_width,1.2,.06)
					hit.shape=glass
					pane.add_child(hit)
					pane.position=Vector3(x,y+1.5,z)
					_output.add_child(pane)
				continue
			_box("Paper", Vector3(x,y+1.5,z), Vector3(bay_width,1.2,0.06), paper, true)
			for bar in range(-3,4):
				if rng.randf() < decay*0.42:
					continue
				_box("Lattice", Vector3(x+bar*bay_width/8,y+1.5,z+0.06), Vector3(0.06,1.2,0.07), frame)
			if rng.randf() < decay:
				_box("Repair",Vector3(x,y+1.36,z+0.14),Vector3(bay_width*0.83,0.17,0.06),frame)
				_output.get_child(-1).rotation.z = rng.randf_range(-0.29,0.29)
			for h in [0.9,1.2,1.8,2.1]:
				_box("Rail", Vector3(x,y+h,z+0.06), Vector3(bay_width,0.07,0.07), frame)
		for side in [-1,1]:
			for j in 3:
				_box("SidePost", Vector3(side*w/2,y+storey/2,z-j*depth/2), Vector3(0.22,storey,0.22), frame)
			for h in [0.18,storey-0.13]:
				_box("SideRail", Vector3(side*w/2,y+h,0),Vector3(0.2,0.22,depth),frame)

func _canopy(w: float,z: float,y: float,frame: Material) -> void:
	if y > 0.0:
		return
	var reach := 1.16 if style == Style.INN else 0.86
	_box("Awning",Vector3(0,storey-0.42,z+reach/2),Vector3(w+0.6,0.12,reach+0.22),frame)
	_output.get_child(-1).rotation.x = 0.18
	for i in ceili(w/0.32):
		var x := -w/2 + i*0.32
		_box("Rafter",Vector3(x,storey-0.51,z+reach/2),Vector3(0.09,0.13,reach+0.34),frame)
		_output.get_child(-1).rotation.x = 0.18
	for side in [-1,1]:
		_box("ShopPost",Vector3(side*(w/2-0.1),storey/2-0.26,z+reach-0.12),Vector3(0.18,storey-0.46,0.18),frame,true)
	if style == Style.SHOP and bays >= 3:
		_box("Counter",Vector3(-bay_width,0.44,z+0.3),Vector3(bay_width-0.4,0.88,0.62),frame,true)

func _interior(level: int,w: float,y: float,frame: Material,wall: Material) -> void:
	var run := stair_run()
	var lane := 1.8
	var x := (w-lane)/2
	if level == 0 or not has_stairs():
		_box("Floor",Vector3(0,y-0.08,0),Vector3(w,0.16,depth),frame,true)
	else:
		_box("Floor",Vector3(-lane/2,y-0.08,0),Vector3(w-lane,0.16,depth),frame,true)
		for side in [-1,1]:
			_box("Landing",Vector3(x,y-0.08,side*(depth+run)/4),Vector3(lane,0.16,(depth-run)/2),frame,true)
		_box("Guard",Vector3(x-lane/2,y+0.48,0),Vector3(0.1,0.96,run),frame,true)
	if partitions and bays >= 3:
		for side in [-1,1]:
			var length := (depth-1.64)/2
			_box("Screen",Vector3(-bay_width/2,y+storey/2,side*(length/2+0.82)),Vector3(0.13,storey,length),wall,true)
			_box("Jamb",Vector3(-bay_width/2,y+storey/2,side*0.82),Vector3(0.19,storey,0.13),frame,true)
		_box("Header",Vector3(-bay_width/2,y+storey-0.2,0),Vector3(0.19,0.4,1.7),frame,true)
	if level+1 >= floors or not has_stairs():
		return
	var n := ceili(storey/0.17)
	for i in n:
		var f := (i+0.5)/n
		_box("Tread",Vector3(x,y+storey*f,run*(0.5-f)),Vector3(lane,storey/n,run/n+0.006),frame)
	# A continuous collider prevents a capsule catching on individual risers.
	var angle := atan2(storey,run)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(lane,0.12,Vector2(run,storey).length())
	shape.shape = box
	body.rotation.x = angle
	body.position = Vector3(x,y+storey/2,0)-body.basis.y*0.06
	body.add_child(shape)
	if collision:
		_output.add_child(body)
	else:
		body.free()
	_box("Stringer",Vector3(x-lane/2,y+storey/2+0.35,0),Vector3(0.11,0.85,box.size.z),frame,true)
	_output.get_child(-1).rotation.x = angle

## Only generated boxes enter the batch. Keep the original collider transforms.
func _batch() -> void:
	var groups := _details
	for piece in _boxes:
		var mat = piece.mesh.material
		if not groups.has(mat):
			groups[mat] = []
		groups[mat].append(piece.transform.scaled_local(piece.mesh.size))
		piece.mesh = null
	for mat in groups:
		var mesh := BoxMesh.new()
		mesh.material = mat
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = groups[mat].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i,groups[mat][i])
		var view := MultiMeshInstance3D.new()
		view.multimesh = multi
		_output.add_child(view)

## Include porch and leave a passage in front of the door.
func scatter_outline(target: Node3D) -> PackedVector2Array:
	var x := bays*bay_width/2+0.18
	var z := depth/2
	var front: float = z + [0.2,1.3,1.1,0.94,0.94][style]
	if household_details and bays>=3:
		front=z+[.74,1.62,1.22,.94,.94][style]
	var door := minf(x-0.01,bay_width/2)
	var poly := PackedVector2Array()
	var tr := target.global_transform.affine_inverse()*global_transform
	for pt in [Vector2(-x,-z-0.12),Vector2(x,-z-0.12),Vector2(x,front),Vector2(door,front),
			Vector2(door,front+1.4),Vector2(-door,front+1.4),Vector2(-door,front),Vector2(-x,front)]:
		var v := tr*Vector3(pt.x,0,pt.y)
		poly.append(Vector2(v.x,v.z))
	return poly

## Contact follows the wall plates, not the much wider circulation exclusion.
func environment_shapes(target: Node3D) -> Array:
	var tr := target.global_transform.affine_inverse()*global_transform
	var x := bays*bay_width*0.5
	var z := depth*0.5
	var gap := bay_width*0.5 if open_door and not exterior_only else 0.0
	var wall := PackedVector2Array()
	for point in [Vector3(-gap,0,z),Vector3(-x,0,z),Vector3(-x,0,-z),
			Vector3(x,0,-z),Vector3(x,0,z),Vector3(gap,0,z)]:
		var p: Vector3 = tr*point
		wall.append(Vector2(p.x,p.z))
	return [{"kind":"wall","points":wall},{"kind":"shelter","points":wall.slice(1,5)}]
