@tool
extends MeshInstance3D
## Origin at the lip. Local +Z points downstream and +X spans the channel.

@export_range(0.5,80.,0.1) var drop_height := 8.:
	set(value):
		drop_height = maxf(.5,value)
		_refresh()
@export_range(0.2,30.,0.1) var reach := 3.:
	set(value):
		reach = maxf(.2,value)
		_refresh()
@export_range(0.3,40.,0.1) var width := 4.65:
	set(value):
		width = maxf(.3,value)
		_refresh()
@export_range(1,12) var streams := 4:
	set(value):
		streams = clampi(value,1,12)
		_refresh()
@export var stream_seed := 943:
	set(value):
		stream_seed = value
		_refresh()
## Static scenery. Call rebuild() after moving the meshes.
@export var obstacles: Array[NodePath] = []:
	set(value):
		obstacles = value
		_refresh()
@export_range(0.,1.,.01) var base_flow := .68:
	set(value):
		base_flow = clampf(value,0.,1.)
		_update_flow()
@export_range(0.,1.,.01) var rain_gain := .32:
	set(value):
		rain_gain = clampf(value,0.,1.)
		_update_flow()
@export_range(0.,2.,.01) var mist := 1.:
	set(value):
		mist = clampf(value,0.,2.)
		_water.set_shader_parameter("mist",mist)
@export_range(0.,1.,.01) var daylight := 1.:
	set(value):
		daylight = clampf(value,0.,1.)
		_water.set_shader_parameter("daylight",daylight)

var impacts := PackedVector3Array()
var flow := 0.
var _rain := 0.
var _water := ShaderMaterial.new()
var _effects: Node3D
var _pending := false
const QUAD := [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]

func _ready() -> void:
	rebuild()

func _refresh() -> void:
	if is_inside_tree() and not _pending:
		_pending = true
		_flush.call_deferred()

func _flush() -> void:
	if _pending and is_inside_tree():
		rebuild()

func set_rain(strength: float, _seconds: float) -> void:
	_rain = clampf(strength,0.,1.)
	_update_flow()

func _update_flow() -> void:
	flow = minf(1.,base_flow + rain_gain*_rain)
	_water.set_shader_parameter("flow",flow)
	if _effects:
		_effects.visible = flow > .05

func rebuild() -> void:
	_pending = false
	_water.shader = preload("curtain.gdshader")
	_water.render_priority = 2
	_water.set_shader_parameter("daylight",daylight)
	_water.set_shader_parameter("mist",mist)
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	if _effects:
		_effects.free()
	_effects = Node3D.new()
	add_child(_effects,false,Node.INTERNAL_MODE_BACK)
	_update_flow()
	impacts.clear()
	var faces := PackedVector3Array()
	for path in obstacles:
		var rock := get_node_or_null(path) as MeshInstance3D
		if rock and rock != self and rock.mesh:
			faces.append_array((global_transform.affine_inverse()*rock.global_transform)*rock.mesh.get_faces())
	var collision := TriangleMesh.new()
	if not faces.is_empty():
		collision.create_from_faces(faces)
	var rng := RandomNumberGenerator.new()
	rng.seed = stream_seed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(_water)
	var left := -.5*width
	for k in streams:
		var right := width*((k+1.+rng.randf_range(-.24,.24))/streams-.5) if k+1<streams else .5*width
		_jet(st,(left+right)*.5,(right-left)*.94,rng.randf_range(.8,1.22),k,collision if not faces.is_empty() else null)
		left = right
	var pool := Vector3(0.,.075-drop_height,reach*1.18)
	_fan(st,pool,width*1.48,minf(width*1.12,reach*1.68),1,0.)
	var height := minf(drop_height*.28,width*.57)
	for layer in 3:
		var center := pool + Vector3((layer-1)*width*.18,.02,layer*reach*.14)
		_fan(st,center,width*(1.25-.15*layer),height*(1.-.17*layer),2,layer*3.14)
	_spray(pool,width*.49,144)
	st.index()
	mesh = st.commit()
	extra_cull_margin = width*.15

func _jet(st: SurfaceTool, center: float, span: float, speed: float, k: int, collision: TriangleMesh) -> void:
	var previous := PackedVector3Array()
	var hit := false
	for j in 29:
		var t := j/28.
		var row := PackedVector3Array()
		for h in 11:
			var v := (h/10.-.5)*span
			var travel := lerpf(speed,1.14,t*t)+.085*sin(7.*v+k)
			var x := center*(1.+.17*t*t)+v*(1.+.58*t*t)
			x += minf(.22,span*.21)*(.8*t*sin(5.*t+2.7*k)+.34*sin(k+t*7.))
			var p := Vector3(x,.026-(drop_height+.22)*t*t,reach*(t*travel-.026+.035*sin(12.*v+4.*k+t*5.)))
			row.append(p)
			if j == 0:
				continue
			if collision and not hit and h in [2,5,8]:
				var contact := collision.intersect_segment(previous[h],p)
				if not contact.is_empty():
					var point: Vector3 = contact.position
					impacts.append(point)
					_spray(point,.12,38)
					_fan(st,point,minf(span*1.6,1.6),minf(drop_height*.14,1.1),2,k*1.7)
					hit = true
			if h > 0:
				for uv in QUAD:
					var column := h-1+int(uv.x)
					st.set_uv(Vector2(column/10.,(j-1+uv.y)/28.))
					st.set_uv2(Vector2(k*8.1,0))
					st.add_vertex(row[column] if uv.y else previous[column])
		previous = row

func _fan(st: SurfaceTool, origin: Vector3, span: float, depth: float, kind: int, phase: float) -> void:
	for uv in QUAD:
		st.set_uv(uv)
		st.set_uv2(Vector2(phase,kind))
		var offset := Vector3(0.,0.,(uv.y-.5)*depth) if kind == 1 else Vector3(0.,uv.y*depth,uv.y*depth*.24)
		st.add_vertex(origin+Vector3.RIGHT*(uv.x-.5)*span+offset)

func _spray(point: Vector3, radius: float, count: int) -> void:
	var spray := CPUParticles3D.new()
	spray.amount = count
	spray.lifetime = .8
	spray.preprocess = .85
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(radius,.04,minf(.52,radius))
	spray.direction = Vector3(0.,1.,.48)
	spray.spread = 46.
	spray.initial_velocity_min = 2.3
	spray.initial_velocity_max = minf(5.4,2.5+drop_height*.5)
	spray.scale_amount_min = .016
	spray.scale_amount_max = .052
	var drop := SphereMesh.new()
	drop.radial_segments = 5
	drop.rings = 2
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("daeeeb")
	drop.material = white
	spray.mesh = drop
	spray.cast_shadow = SHADOW_CASTING_SETTING_OFF
	spray.position = point
	_effects.add_child(spray)
