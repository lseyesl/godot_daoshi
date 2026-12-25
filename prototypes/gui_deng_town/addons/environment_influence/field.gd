@tool
extends Node3D

const Raster = preload("raster.gd")
signal baked
enum View { BEAUTY, WETNESS, GROWTH, CONTACT, EXPOSURE, POOLS }
@export_range(4.0,128.0) var extent := 32.0:
	set(value):
		extent = clampf(value,4,128)
		_schedule()
@export_range(32,512,16) var resolution := 160:
	set(value):
		resolution = clampi(value,32,512)
		_schedule()
@export_range(0.,1.) var rain := 0.55:
	set(value):
		rain = clampf(value,0,1)
		_schedule()
@export_range(0.5,8.0) var bank_reach := 3.2:
	set(value):
		bank_reach = value
		_schedule()
@export var materials: Array[ShaderMaterial] = []:
	set(value):
		materials = value
		_schedule()
@export var view: View = View.BEAUTY:
	set(value):
		view = value
		if is_inside_tree() and mask:
			_bind()
@export_tool_button("Bake") var bake_now = rebuild

var mask: Image
var pools: Image
var _weather_data: Image
var weather_texture: ImageTexture
var _surface_water := -1.0
var _zones: ImageTexture
var _puddles: ImageTexture
var _pending := false
var _sources := []

func _enter_tree() -> void:
	set_notify_transform(true)
	get_parent().child_order_changed.connect(_schedule)
	child_order_changed.connect(_schedule)
	_schedule()

func _exit_tree() -> void:
	get_parent().child_order_changed.disconnect(_schedule)
	child_order_changed.disconnect(_schedule)
	_disconnect_sources()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_node_ready():
		_schedule()

func _schedule() -> void:
	if is_inside_tree() and not _pending:
		_pending = true
		_flush.call_deferred()

func _flush() -> void:
	if _pending:
		rebuild()

func _disconnect_sources() -> void:
	for node in _sources:
		if is_instance_valid(node) and node.is_connected("footprint_changed",_schedule):
			node.disconnect("footprint_changed",_schedule)
	_sources.clear()

func _watch(node: Node) -> void:
	if node.has_signal("footprint_changed"):
		node.connect("footprint_changed",_schedule)
		_sources.append(node)

func rebuild() -> void:
	_pending = false
	if not is_inside_tree():
		return
	_disconnect_sources()
	var origin := Vector2.ONE*(-extent/2)
	var step := extent/resolution
	mask = Image.create(resolution,resolution,false,Image.FORMAT_RGBA8)
	mask.fill(Color(0,0,0,1))
	pools = Image.create(resolution,resolution,false,Image.FORMAT_R8)
	for node in get_parent().get_children():
		if not node.has_method("environment_shapes"):
			continue
		_watch(node)
		for shape in node.environment_shapes(self):
			var points: PackedVector2Array = shape.points
			if points.size()<2:
				continue
			match shape.kind:
				"shelter":
					Raster.shelter(mask,origin,step,points)
				"wall","bank","drain":
					for i in range(1,points.size()):
						match shape.kind:
							"bank": Raster.segment(mask,origin,step,points[i-1],points[i],bank_reach,Vector3(1,0.95,0))
							"wall": Raster.segment(mask,origin,step,points[i-1],points[i],0.84,Vector3(0.22,0.6,1))
							"drain": Raster.segment(mask,origin,step,points[i-1],points[i],0.78,Vector3(0.58,0.42,0.28))
	for child in get_children():
		if child.has_method("stamp") and child.has_signal("footprint_changed"):
			_watch(child)
			child.stamp(self,[mask,pools],origin,step)
	_weather_data = Image.create(resolution,resolution,false,Image.FORMAT_RGBA8)
	for y in resolution:
		for x in resolution:
			var c := mask.get_pixel(x,y)
			var f := smoothstep(0.,3.,mini(mini(x,y),mini(resolution-1-x,resolution-1-y)))
			var dip := pools.get_pixel(x,y).r
			_weather_data.set_pixel(x,y,Color(c.r,dip,f,c.a))
			var water := c.a*dip*smoothstep(0.18,0.86,rain+c.r*0.5)
			c.r = minf(1.0,c.r+rain*0.46+water*0.55)*c.a
			c.g = maxf(c.g,c.r*0.34)*c.a*(1.0-water)
			mask.set_pixel(x,y,c*f)
			pools.set_pixel(x,y,Color(water*f,0,0))
	weather_texture = ImageTexture.create_from_image(_weather_data)
	_zones = ImageTexture.create_from_image(mask)
	_puddles = ImageTexture.create_from_image(pools)
	_bind()
	baked.emit()

func _bind() -> void:
	for mat in materials:
		if mat:
			mat.set_shader_parameter("zones",_zones)
			mat.set_shader_parameter("pools",_puddles)
			mat.set_shader_parameter("field_inverse",global_transform.affine_inverse())
			mat.set_shader_parameter("extent",extent)
			mat.set_shader_parameter("mode",view)
			mat.set_shader_parameter("weather_data",weather_texture)
			mat.set_shader_parameter("surface_water",_surface_water)

## Weather changes only the dynamic wetness. Ecological masks remain stable.
func set_surface_water(value: float) -> void:
	var next := -1.0 if value<0 else clampf(value,0,1)
	if next == _surface_water:
		return
	_surface_water = next
	for mat in materials:
		if mat:
			mat.set_shader_parameter("surface_water",next)

func set_rainfall(strength: float, seconds: float) -> void:
	for mat in materials:
		if mat:
			mat.set_shader_parameter("rainfall",Vector2(strength,seconds))

func exposure_world(world: Vector3) -> float:
	if not _weather_data:
		return 1.0
	var p := to_local(world)
	if maxf(absf(p.x),absf(p.z)) >= extent*0.5:
		return 1.0
	return _read(_weather_data,world).a

func _pool(c: Color) -> float:
	return c.a*c.g*smoothstep(0.18,0.86,_surface_water+c.r*0.5)

func sample_world(world: Vector3) -> Color:
	var zone := _read(mask,world)
	if _surface_water >= 0:
		var c := _read(_weather_data,world)
		zone.r = minf(1.,c.r+_surface_water*0.46+_pool(c)*0.55)*c.a*c.b
	return zone

func puddle_world(world: Vector3) -> float:
	if _surface_water >= 0:
		var c := _read(_weather_data,world)
		return _pool(c)*c.b
	return _read(pools,world).r

func _read(image: Image,world: Vector3) -> Color:
	if not image:
		return Color.TRANSPARENT
	var p := to_local(world)
	var uv := Vector2(p.x,p.z)/extent+Vector2.ONE*0.5
	if not Rect2(Vector2.ZERO,Vector2.ONE).has_point(uv):
		return Color.TRANSPARENT
	return image.get_pixelv(Vector2i(uv*Vector2(image.get_size())))
