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

enum Form { OVERHANG, FLUSH, HIP_GABLE, HIP, PYRAMID }
@export var form: Form = Form.OVERHANG:
	set(value):
		form = value
		_schedule()
@export var auto_fit := false:
	set(value):
		auto_fit = value
		if is_inside_tree() and value and get_parent().has_method("fit_roof"):
			get_parent().fit_roof(self)
@export_range(0., 0.8) var upturn := 0.34:
	set(value):
		upturn = value
		_schedule()

func fit_building(w: float,d: float,h: float,wear: float,seed_id: int) -> void:
	if not auto_fit:
		return
	span = w
	depth = d
	position = Vector3.UP*h
	damage = wear*0.48
	seed_value = seed_id

@export var mid_poly := false:
	set(value):
		mid_poly = value
		_schedule()

var _output: Node3D
var _pending := false

func _ready() -> void:
	_schedule()
	if auto_fit and get_parent().has_method("fit_roof"):
		get_parent().fit_roof(self)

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

func _batch(parts: Array, mat: Material, tint: Color, mesh: Mesh = null) -> void:
	if parts.is_empty():
		return
	if not mesh:
		mesh = BoxMesh.new()
	if not mat:
		mat = StandardMaterial3D.new()
		mat.albedo_color = tint
	if mesh is PrimitiveMesh:
		mesh.material = mat
	else:
		mesh.surface_set_material(0,mat)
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

var _half: float
var _run: float
var _ridge: float
var _start: float

func _edge(t: float) -> float:
	return lerpf(_ridge,_half,clampf((t-_start)/(1.0-_start),0,1))

func _point(end: bool,side: int,t: float,u: float) -> Vector3:
	var x := _edge(t)
	var z := _run*t
	if end:
		x *= side
		z *= u
	else:
		x *= u
		z *= side
	var curl := 0.0 if form == Form.FLUSH else upturn
	var y := _height(t)+curl*pow(absf(x)/_half,5)*pow(absf(z)/_run,4)
	return Vector3(x,y,z)

func _strip(a: Vector3,b: Vector3,w: float,h: float) -> Transform3D:
	var dir := b-a
	var basis := Basis.looking_at(dir.normalized(),Vector3.UP)
	return Transform3D(basis.scaled_local(Vector3(w,h,dir.length()+0.012)),(a+b)/2)

func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	var cross := (b-a).cross(c-a)
	if cross.length_squared() < 0.00000001:
		return
	var order := [a,b,c] if cross.y <= 0 else [a,c,b]
	for v in order:
		st.set_uv(Vector2(v.x+v.y,v.z+v.y))
		st.add_vertex(v)

func _generate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_half = span/2 + (0.08 if form == Form.FLUSH else overhang)
	_run = depth/2 + overhang
	_ridge = _half
	_start = 0.0
	if form == Form.HIP_GABLE:
		_start = 0.55
		_ridge = _half - minf(_run*0.45,_half*0.5)
	elif form == Form.HIP:
		_ridge = maxf(_half*0.14,_half-_run)
	elif form == Form.PYRAMID:
		_ridge = 0.0
	var boards := SurfaceTool.new()
	boards.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ridges := []
	var brackets := []
	var caps := []
	var barrels := []
	var rafters := []
	var bosses := []
	var eaves := []
	var ends := []
	if _ridge > 0:
		ridges.append(Transform3D(Basis.from_scale(Vector3(_ridge*2+0.38,0.24,0.26)),Vector3.UP*(rise+0.1)))
	else:
		ridges.append(Transform3D(Basis.from_scale(Vector3(0.3,0.9,0.3)),Vector3.UP*(rise+0.28)))
	for side in [-1,1]:
		if _ridge > 0:
			ridges.append(_strip(Vector3(side*_ridge,rise+0.14,0),Vector3(side*(_ridge+0.31),rise+0.48,0),0.18,0.2))
		for end in [false,true]:
			if end and form < Form.HIP_GABLE:
				continue
			var first := _start if end else 0.0
			var rows := maxi(4,ceili((_run if not end else _half-_ridge)/0.32))
			var cols := ceili(2*(_run if end else _half)/0.29)
			var cuts := PackedFloat32Array()
			for row in rows+1:
				cuts.append(lerpf(first,1.0,float(row)/rows))
			if not end and _start>0:
				cuts.append(_start)
				cuts.sort()
			for row in cuts.size()-1:
				var a := cuts[row]
				var b := cuts[row+1]
				if b-a<0.0001:
					continue
				if not end:
					for corner in [-1,1]:
						ridges.append(_strip(_point(false,side,a,corner)+Vector3.UP*0.09,_point(false,side,b,corner)+Vector3.UP*0.09,0.17,0.18))
				for i in cols:
					var u := 2.0*i/cols-1
					var v := 2.0*(i+1)/cols-1
					var p := _point(end,side,a,u)
					var q := _point(end,side,a,v)
					var r := _point(end,side,b,v)
					var s := _point(end,side,b,u)
					_tri(boards,p,q,r)
					_tri(boards,r,s,p)
					if row == cuts.size()-2:
						eaves.append(_strip(s,r,0.14,0.17))
					if rng.randf() < damage:
						continue
					var from := (p+q)/2
					var to := (r+s)/2
					var axis := (to-from).normalized()
					var width := ((s-r)+(p-q))/2
					var across := width.normalized()
					var normal := axis.cross(across).normalized()
					if normal.y < 0:
						across = -across
						normal = -normal
					var basis := Basis(across*width.length()*0.98,normal*0.055,(to-from)*1.04)
					caps.append(Transform3D(basis,(from+to)/2+normal*0.037))
					if mid_poly:
						var seam := _strip(p,s,.094,.063)
						seam.origin += normal*.059
						barrels.append(seam)
					else:
						caps.append(_strip(p+normal*0.078,s+normal*0.078,0.056,0.068))
					if row == cuts.size()-2:
						var outward := Vector3(side,0,0) if end else Vector3(0,0,side)
						var direction := Basis(Quaternion(Vector3.UP,outward))
						ends.append(Transform3D(direction,s+outward*0.09))
						if mid_poly:
							bosses.append(Transform3D(direction.scaled_local(Vector3(.61,.58,.61)),s+outward*.134))
							rafters.append(_strip(to-outward*minf(overhang,.52)-Vector3.UP*.11,
								to+outward*.052-Vector3.UP*.11,.092,.096))
		if close_gables and form <= Form.HIP_GABLE:
			var limit := _start if form == Form.HIP_GABLE else minf(1.,depth/2/_run)
			var x: float = side*minf(span/2,_ridge)
			var bottom := _height(limit) if form == Form.HIP_GABLE else 0.0
			for i in 32:
				var a := limit*(i/16.0-1)
				var b := limit*((i+1)/16.0-1)
				var p := Vector3(x,bottom,a*_run)
				var q := Vector3(x,bottom,b*_run)
				var r := Vector3(x,_height(absf(b)),q.z)
				var s := Vector3(x,_height(absf(a)),p.z)
				_tri(boards,p,q,r)
				_tri(boards,r,s,p)
		var bays := ceili(span/3.0)
		for i in bays+1:
			var p := Vector3(span*(float(i)/bays-0.5),-0.12,side*depth/2)
			for j in 3:
				var size := Vector3(0.32+0.23*j,0.13,0.3+0.1*j)
				brackets.append(Transform3D(Basis.from_scale(size),p+Vector3(0,0.12*j-0.2,side*(0.1*j+0.06))))
			brackets.append(Transform3D(Basis.from_scale(Vector3(0.18,0.17,1.7*overhang)),p+Vector3.UP*0.1))
	_batch(ridges,tiles,Color("33363b"))
	_batch(brackets,wood,Color("73412c"))
	_batch(caps,tiles,Color("42484b"),_plate() if mid_poly else null)
	_batch(eaves,wood,Color("482e23"))
	var disc := CylinderMesh.new()
	disc.top_radius = 0.083
	disc.bottom_radius = 0.083
	disc.height = 0.065
	disc.radial_segments = 10
	disc.rings = 0
	_batch(ends,tiles,Color("515459"),disc)
	if mid_poly:
		_batch(barrels,tiles,Color("515459"),_barrel())
		var boss := disc.duplicate() as CylinderMesh
		boss.radial_segments = 6
		_batch(bosses,tiles,Color("67665a"),boss)
		_batch(rafters,wood,Color("66402e"))
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color("392b26")
	boards.set_material(mat)
	boards.generate_normals()
	var shell := MeshInstance3D.new()
	shell.mesh = boards.commit()
	_output.add_child(shell)


## Four strips on a unit arch. Local -Z follows the existing seam.
func _barrel() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		for uv in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
			var angle:float = PI*(i+uv.x)/4.
			st.set_normal(Vector3(-cos(angle),sin(angle)*.5,0).normalized())
			st.set_uv(Vector2(angle/PI,uv.y))
			st.add_vertex(Vector3(-.5*cos(angle),sin(angle),.5-uv.y))
	return st.commit()

## The continuous roof deck closes the underside. Only the top and downhill lip show.
func _plate() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for front in [false,true]:
		for uv in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			st.set_normal(Vector3.BACK if front else Vector3.UP)
			st.set_uv(uv)
			st.add_vertex(Vector3(uv.x-.5,.5-uv.y,.5) if front else Vector3(uv.x-.5,.5,uv.y-.5))
	return st.commit()
