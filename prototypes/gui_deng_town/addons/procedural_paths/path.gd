@tool
extends Path3D

@export_range(0.9, 10.) var width := 3.0:
	set(value):
		width = value
		_schedule()
@export_range(0.15, 2.) var slab_length := 0.55:
	set(value):
		slab_length = value
		_schedule()
@export var stairs := false:
	set(value):
		stairs = value
		_schedule()
@export_range(0.08, 0.25) var max_rise := 0.16:
	set(value):
		max_rise = value
		_schedule()
@export var drains := true:
	set(value):
		drains = value
		_schedule()
@export var collision := true:
	set(value):
		collision = value
		_schedule()
@export var stone: Material:
	set(value):
		stone = value
		_schedule()

var _output: Node3D
var _pending := false

func _ready() -> void:
	if curve == null:
		curve = Curve3D.new()
		curve.add_point(Vector3.ZERO)
		curve.add_point(Vector3(0, 0, 6))
	curve_changed.connect(_schedule)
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

## Sweep shared cross sections so curved paving has no open seams.
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	st.set_color(color)
	for p in [a,b,c,a,c,d]:
		st.set_uv(Vector2(p.x,p.z))
		st.add_vertex(p)

func _section(distance: float) -> Array:
	var pos := curve.sample_baked(distance)
	var tangent := curve.sample_baked(minf(distance+0.02,curve.get_baked_length())) - curve.sample_baked(maxf(distance-0.02,0))
	var right := Vector3.UP.cross(tangent).normalized()
	return [pos-right*width/2,pos+right*width/2,right]

func _generate() -> void:
	if not curve or curve.point_count < 2 or curve.get_baked_length() < 0.01:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := curve.get_baked_length()
	var steps := ceili(length/slab_length)
	var last := _section(0)
	var dark := Color("393b39")
	var slab := 0
	for i in steps:
		var start := length*i/steps
		var end := length*(i+1)/steps
		var n := 1
		if stairs:
			n = maxi(1,ceili(absf(curve.sample_baked(end).y-last[0].y)/max_rise))
		for j in n:
			var next := _section(lerpf(start,end,float(j+1)/n))
			if stairs:
				var y := lerpf(curve.sample_baked(start).y,curve.sample_baked(end).y,float(j+1)/n)
				next[0].y = y
				next[1].y = y
			var a: Vector3 = last[0]
			var b: Vector3 = last[1]
			var c: Vector3 = next[1]
			var d: Vector3 = next[0]
			if stairs and not is_equal_approx(a.y,d.y):
				if d.y > a.y:
					a.y = d.y
					b.y = d.y
					_quad(st,last[0],last[1],b,a,dark)
				else:
					c.y = a.y
					d.y = a.y
					_quad(st,d,c,next[1],next[0],dark)
			_quad(st,a,b,c,d,Color("88847b") if slab%2 else Color("797873"))
			for edge in [[a,d,-1],[b,c,1]]:
				var p: Vector3 = edge[0]
				var q: Vector3 = edge[1]
				var v: Vector3 = last[2]*edge[2]
				var u: Vector3 = next[2]*edge[2]
				var down := Vector3.DOWN*(0.75 if stairs else 0.32)
				_quad(st,p,q,q+down,p+down,dark)
				if drains:
					var dip := Vector3.DOWN*0.08
					_quad(st,p+dip,q+dip,q+dip+u*0.22,p+dip+v*0.22,dark)
					_quad(st,p+v*0.22,q+u*0.22,q+u*0.32,p+v*0.32,Color("64625e"))
					_quad(st,p+v*0.22,q+u*0.22,q+u*0.22+down,p+v*0.22+down,dark)
			last = next
			slab += 1
	var mat := stone
	if not mat:
		mat = StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	st.generate_normals()
	var view := MeshInstance3D.new()
	view.mesh = st.commit()
	_output.add_child(view)
	if collision:
		view.create_trimesh_collision()
