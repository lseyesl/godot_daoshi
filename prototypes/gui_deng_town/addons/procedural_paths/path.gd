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

@export var join_paths := true:
	set(value):
		join_paths = value
		_schedule()
@export var priority := 0:
	set(value):
		priority = value
		_schedule()
@export var project_to_ground := false:
	set(value):
		project_to_ground = value
		_schedule()
@export_flags_3d_physics var ground_mask := 4:
	set(value):
		ground_mask = value
		_schedule()
@export_range(0.,0.5) var surface_offset := 0.035:
	set(value):
		surface_offset = value
		_schedule()
@export_range(0.,0.4) var curb_height := 0.045:
	set(value):
		curb_height = value
		_schedule()
@export_range(0.05,0.5) var gutter_width := 0.22:
	set(value):
		gutter_width = value
		_schedule()

@export_tool_button("Reproject") var reproject = _schedule
signal footprint_changed
var _cuts := []
var _openings := []
var _faces := PackedVector3Array()
@export_range(.35,1.5,.05) var flag_width := .76:
	set(value):
		flag_width = clampf(value,.35,1.5)
		_schedule()

@export var mid_poly := false:
	set(value):
		mid_poly = value
		_schedule()

var _output: Node3D
var _pending := false

func _enter_tree() -> void:
	get_parent().child_order_changed.connect(_queue_only)
	_queue_only()

func _ready() -> void:
	if curve == null:
		curve = Curve3D.new()
		curve.add_point(Vector3.ZERO)
		curve.add_point(Vector3(0, 0, 6))
	set_notify_transform(true)
	curve_changed.connect(_schedule)
	_schedule()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_node_ready():
		_schedule()

func _exit_tree() -> void:
	if get_parent().child_order_changed.is_connected(_queue_only):
		get_parent().child_order_changed.disconnect(_queue_only)

func _queue_only() -> void:
	if is_inside_tree() and not _pending:
		_pending = true
		rebuild.call_deferred()

func _invalidate_neighbors() -> void:
	if not is_inside_tree():
		return
	for node in get_parent().get_children():
		if node != self and node.has_method("path_outline"):
			node._queue_only()

func _refresh_layout() -> void:
	_cuts.clear()
	_openings.clear()
	_faces.clear()
	if not join_paths:
		return
	for node in get_parent().get_children():
		if node == self or not node.has_method("path_outline") or not node.join_paths:
			continue
		var shape = node.path_outline(self,0.0)
		if shape.size() < 3:
			continue
		_openings.append(node.path_outline(self, node.edge_width()+0.12))
		if node.priority > priority or (node.priority == priority and node.get_index() < get_index()):
			_cuts.append(shape)

func edge_width() -> float:
	return gutter_width+0.1 if drains else 0.0

func path_outline(target: Node3D, extra: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	if not curve or curve.point_count < 2 or curve.get_baked_length() < 0.01:
		return left
	var length := curve.get_baked_length()
	var steps := ceili(length/slab_length)
	var tr := target.global_transform.affine_inverse()*global_transform
	for i in steps+1:
		var section := _section(length*i/steps,false)
		var a: Vector3 = tr*(section[0]-section[2]*extra)
		var b: Vector3 = tr*(section[1]+section[2]*extra)
		left.append(Vector2(a.x,a.z))
		right.append(Vector2(b.x,b.z))
	right.reverse()
	left.append_array(right)
	return left

func scatter_outline(target: Node3D) -> PackedVector2Array:
	return path_outline(target,edge_width())


func _schedule() -> void:
	_queue_only()
	_invalidate_neighbors()

func rebuild() -> void:
	_pending = false
	if not is_inside_tree():
		return
	if is_instance_valid(_output):
		_output.free()
	_output = Node3D.new()
	add_child(_output, false, Node.INTERNAL_MODE_BACK)
	_refresh_layout()
	_generate()
	footprint_changed.emit()

## Sweep shared cross sections so curved paving has no open seams.
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	st.set_color(color)
	for p in [a,b,c,a,c,d]:
		st.set_uv(Vector2(p.x,p.z))
		st.add_vertex(p)

func _project(p: Vector3) -> Vector3:
	if not project_to_ground:
		return p
	var world := to_global(p)
	var query := PhysicsRayQueryParameters3D.create(world+Vector3.UP*50,world-Vector3.UP*50,ground_mask)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return p if hit.is_empty() else to_local(hit.position+Vector3.UP*surface_offset)

func _section(distance: float, conform := true) -> Array:
	var pos := curve.sample_baked(distance)
	var tangent := curve.sample_baked(minf(distance+0.02,curve.get_baked_length())) - curve.sample_baked(maxf(distance-0.02,0))
	var right := Vector3.UP.cross(tangent).normalized()
	var a := pos-right*width/2
	var b := pos+right*width/2
	if conform:
		a = _project(a)
		b = _project(b)
		if stairs:
			a.y = (a.y+b.y)*0.5
			b.y = a.y
	return [a,b,right]

func _paving(st: SurfaceTool, corners: Array, tint: Color, collider: Array, relief := false) -> void:
	var quad := PackedVector2Array()
	for p in corners:
		quad.append(Vector2(p.x,p.z))
	var pieces := [quad]
	for cut in _cuts:
		var remainder := []
		for piece in pieces:
			remainder.append_array(Geometry2D.clip_polygons(piece,cut))
		pieces = remainder
	for piece in pieces:
		var indices := Geometry2D.triangulate_polygon(piece)
		var rim := {}
		st.set_color(tint)
		for idx in indices:
			var uv: Vector2 = piece[idx]
			var base := Geometry2D.get_closest_point_to_segment(uv,quad[0],quad[1])
			var opposite := Geometry2D.get_closest_point_to_segment(uv,quad[3],quad[2])
			var u := clampf((base-quad[0]).length()/maxf(0.0001,quad[0].distance_to(quad[1])),0,1)
			var v := clampf(uv.distance_to(base)/maxf(0.0001,base.distance_to(opposite)),0,1)
			var pos := Vector3(uv.x,_height(corners,u,v),uv.y)
			st.set_uv(uv)
			st.add_vertex(pos)
			if relief:
				rim[idx] = pos
			else:
				_faces.append(Vector3(uv.x,_height(collider,u,v),uv.y))
		if relief and rim.size()==piece.size():
			for i in piece.size():
				var a:Vector3 = rim[i]
				var b:Vector3 = rim[(i+1)%piece.size()]
				_quad(st,a,b,b-Vector3.UP*.021,a-Vector3.UP*.021,tint.darkened(.32))

## Use the unbroken, clipped bed for collisions. Clip the raised flags independently.
func _flags(st:SurfaceTool, corners:Array, row:int):
	var cells := maxi(1,roundi(width/flag_width))
	var across := .009/width
	var along := minf(.15,.009/maxf(.01,corners[0].distance_to(corners[3])))
	var left := 0.
	for i in cells:
		var right := (i+1.)/cells
		if i<cells-1:
			right += (.22 if row%2 else -.22)/cells
		var tile := []
		for uv in [Vector2(left+across,along),Vector2(right-across,along),
				Vector2(right-across,1.-along),Vector2(left+across,1.-along)]:
			var a:Vector3 = corners[0].lerp(corners[1],uv.x)
			var b:Vector3 = corners[3].lerp(corners[2],uv.x)
			tile.append(a.lerp(b,uv.y)+Vector3.UP*.014)
		var tint := Color("88847b").darkened(.035*posmod(hash(Vector2i(row,i)),6))
		_paving(st,tile,tint,[],true)
		left = right

func _height(section: Array, u: float, v: float) -> float:
	return lerpf(lerpf(section[0].y,section[1].y,u),lerpf(section[3].y,section[2].y,u),v)


func _generate() -> void:
	if not curve or curve.point_count < 2 or curve.get_baked_length() < 0.01:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var length := curve.get_baked_length()
	var steps := ceili(length/slab_length)
	var last := _section(0)
	var dark := Color("393b39")
	var base_y := minf(curve.get_point_position(0).y,curve.get_point_position(curve.point_count-1).y)
	var slab := 0
	for i in steps:
		var start := length*i/steps
		var end := length*(i+1)/steps
		var n := 1
		var start_y: float = last[0].y
		var end_y: float = _section(end)[0].y
		if stairs:
			n = maxi(1,ceili(absf(end_y-start_y)/max_rise))
		for j in n:
			var next := _section(lerpf(start,end,float(j+1)/n))
			if stairs:
				var y := lerpf(start_y,end_y,float(j+1)/n)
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
			var tint := Color("88847b") if slab%2 else Color("797873")
			_paving(st,[a,b,c,d],dark if mid_poly else tint,[last[0],last[1],next[1],next[0]])
			if mid_poly: _flags(st,[a,b,c,d],slab)
			for edge in [[a,d,-1],[b,c,1]]:
				var p: Vector3 = edge[0]
				var q: Vector3 = edge[1]
				var v: Vector3 = last[2]*edge[2]
				var u: Vector3 = next[2]*edge[2]
				var mid := Vector2(p.x+q.x,p.z+q.z)*0.5
				if _openings.any(func(poly): return Geometry2D.is_point_in_polygon(mid,poly)):
					continue
				var down := Vector3.DOWN*(maxf(0.75,maxf(p.y,q.y)-base_y+0.24) if stairs else 0.32)
				_quad(st,p,q,q+down,p+down,dark)
				if drains:
					var dip := Vector3.DOWN*0.08
					_quad(st,p+dip,q+dip,q+dip+u*gutter_width,p+dip+v*gutter_width,dark)
					var lip := Vector3.UP*curb_height
					var l := p+v*gutter_width+lip
					var r := q+u*gutter_width+lip
					_quad(st,l,r,r+u*0.1,l+v*0.1,Color("64625e"))
					_quad(st,l,r,r+down,l+down,dark)
					_quad(st,l+v*0.1,r+u*0.1,r+u*0.1+down,l+v*0.1+down,dark)
			last = next
			slab += 1
	if _faces.is_empty():
		return
	var mat := stone
	if not mat:
		mat = StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	st.generate_normals()
	st.generate_tangents()
	var view := MeshInstance3D.new()
	view.mesh = st.commit()
	_output.add_child(view)
	if collision:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var surface := ConcavePolygonShape3D.new()
		surface.set_faces(_faces)
		shape.shape = surface
		body.add_child(shape)
		view.add_child(body)

## Skip junctions exactly where the corresponding gutter geometry stops.
func environment_shapes(target: Node3D) -> Array:
	if not drains:
		return []
	var edges := path_outline(self,gutter_width/2)
	var n := edges.size() >> 1
	var tr := target.global_transform.affine_inverse()*global_transform
	var shapes := []
	for first in [0,n]:
		for i in range(first+1,first+n):
			var middle := (edges[i-1]+edges[i])*0.5
			if _openings.any(func(poly): return Geometry2D.is_point_in_polygon(middle,poly)):
				continue
			var points := PackedVector2Array()
			for pt in [edges[i-1],edges[i]]:
				var v := tr*Vector3(pt.x,0,pt.y)
				points.append(Vector2(v.x,v.z))
			shapes.append({"kind":"drain","points":points})
	return shapes
