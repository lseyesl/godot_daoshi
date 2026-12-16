@tool
extends Path3D
## Edit the Path3D centreline. Width and UV distances are in local metres.
const WATER = preload("water.gdshader")

@export_group("Channel")
@export_range(.3, 60, .1, "or_greater") var width := 7.0:
	set(value):
		width = maxf(.3,value)
		_queue_mesh()
@export var width_profile: Curve:
	set(value):
		if width_profile and width_profile.changed.is_connected(_queue_mesh):
			width_profile.changed.disconnect(_queue_mesh)
		width_profile = value
		if value:
			value.changed.connect(_queue_mesh)
		_queue_mesh()
@export_range(.25, 5, .05) var spacing := .8:
	set(value):
		spacing = maxf(.25,value)
		_queue_mesh()
@export_range(2, 32) var strips := 12:
	set(value):
		strips = maxi(2,value)
		_queue_mesh()
@export_enum("Follow path", "Fixed X") var cross_section := 0:
	set(value):
		cross_section = value
		_queue_mesh()

@export_group("Current")
@export_range(-3,3,.01) var speed := .52
@export_enum("Flow", "Still", "Reverse") var state := 0
@export_range(0,.15,.001) var amplitude := .028:
	set(value):
		amplitude = value
		_apply_style()
@export_range(.25,4,.05) var frequency := 1.0:
	set(value):
		frequency = value
		_apply_style()
@export_group("Appearance")
@export var deep := Color("173f45"):
	set(value):
		deep = value
		_apply_style()
@export var shallow := Color("527873"):
	set(value):
		shallow = value
		_apply_style()
@export_range(.1,6,.05) var optical_depth := 1.65:
	set(value):
		optical_depth = value
		_apply_style()
@export_range(0,1,.01) var daylight := 1.0:
	set(value):
		daylight = value
		_apply_style()
@export_range(0,1,.01) var reflection := .55:
	set(value):
		reflection = value
		_apply_style()
@export_range(0,1,.01) var foam_width := .24:
	set(value):
		foam_width = value
		_apply_style()

## World X/Z of a tributary mouth, where the ribbon edge is not a bank.
@export var mouth_center := Vector2.ZERO:
	set(value):
		mouth_center = value
		_apply_style()
@export_range(0,30,.1) var mouth_radius := 0.0:
	set(value):
		mouth_radius = value
		_apply_style()

var _mesh := MeshInstance3D.new()
var _material := ShaderMaterial.new()
var _dirty := false
var _offset := 0.0
var _age := 10.0

func _init() -> void:
	_material.shader = WATER
	_mesh.name = "WaterSurface"
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.material_override = _material
	_mesh.extra_cull_margin = .3
	add_child(_mesh,false,Node.INTERNAL_MODE_BACK)
	curve_changed.connect(_queue_mesh)

signal footprint_changed

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_node_ready():
		footprint_changed.emit()

func _ready() -> void:
	set_notify_transform(true)
	if not curve:
		curve = Curve3D.new()
		curve.add_point(Vector3(0,0,-6))
		curve.add_point(Vector3(0,0,6))
	_apply_style()
	rebuild()

func _apply_style() -> void:
	if not _material:
		return
	for key in ["amplitude","frequency","deep","shallow","optical_depth","daylight","reflection","foam_width","mouth_center","mouth_radius"]:
		_material.set_shader_parameter(key,get(key))

func _queue_mesh() -> void:
	if is_inside_tree() and not _dirty:
		_dirty = true
		_flush.call_deferred()

func _flush() -> void:
	if _dirty:
		rebuild()

func rebuild() -> void:
	footprint_changed.emit()
	_dirty = false
	_mesh.mesh = null
	if not curve or curve.point_count < 2:
		return
	var length := curve.get_baked_length()
	if length < .01:
		return
	var steps := maxi(1,ceili(length/spacing))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps+1:
		var t := float(i)/steps
		var s := t*length
		var p := curve.sample_baked(s)
		var dir := curve.sample_baked(minf(s+.1,length))-curve.sample_baked(maxf(0,s-.1))
		var side := Vector3.UP.cross(dir).normalized()
		if cross_section == 1 or side.is_zero_approx():
			side = Vector3.RIGHT
		var span := width * (maxf(.01,width_profile.sample(t)) if width_profile else 1.0)
		for j in strips+1:
			var u := float(j)/strips
			st.set_uv(Vector2(u,s))
			st.set_uv2(Vector2(span,minf(s,length-s)))
			st.set_normal(Vector3.UP)
			st.add_vertex(p+side*((u-.5)*span))
			if i and j:
				var k := i*(strips+1)+j
				var a := k-strips-2
				for index in [a,a+1,k,a,k,k-1]:
					st.add_index(index)
	_mesh.mesh = st.commit()

func ripple(world_point: Vector3) -> void:
	_age = 0
	_material.set_shader_parameter("impact",Vector2(world_point.x,world_point.z))
	_material.set_shader_parameter("age",0.0)

func _process(delta: float) -> void:
	if state != 1:
		_offset += delta*speed*(-1 if state == 2 else 1)
		_material.set_shader_parameter("offset_m",_offset)
	if _age < 3.0:
		_age += delta
		_material.set_shader_parameter("age",_age)

## Instances without obstacles have no flow texture or wake cost.
func bake_obstacles(bounds:Rect2, obstacles:Array, direction:Vector2) -> void:
	var mask=preload("flow_map.gd").bake(bounds,obstacles,direction)
	_material.set_shader_parameter("flow_map",ImageTexture.create_from_image(mask))
	_material.set_shader_parameter("flow_bounds",Vector4(bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y))

## Use the actual strip edges, including the width profile and fixed-X channels.
func scatter_outline(target: Node3D) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	if not _mesh.mesh:
		return left
	var tr := target.global_transform.affine_inverse()*global_transform
	var vertices: PackedVector3Array = _mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in range(0,vertices.size()-strips,strips+1):
		var a := tr*vertices[i]
		var b := tr*vertices[i+strips]
		left.append(Vector2(a.x,a.z))
		right.append(Vector2(b.x,b.z))
	right.reverse()
	left.append_array(right)
	return left

func environment_shapes(target: Node3D) -> Array:
	var edges := scatter_outline(target)
	var n := edges.size() >> 1
	return [{"kind":"bank","points":edges.slice(0,n)},{"kind":"bank","points":edges.slice(n)}]

## Optional stylized reflection. XYZ in world metres, W controls intensity.
var lantern:Vector4 = Vector4.ZERO:
	set(value):
		lantern = value
		_material.set_shader_parameter("lantern",value)

## Separate weather ripple layer, independent of the player impact and flow controls.
func set_rain(intensity: float, seconds: float) -> void:
	_material.set_shader_parameter("rain_strength",clampf(intensity,0,1))
	_material.set_shader_parameter("rain_seconds",seconds)
