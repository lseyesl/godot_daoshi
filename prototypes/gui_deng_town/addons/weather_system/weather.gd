extends Node3D
## One controller per scene. The field, water and fog connections are optional.
const RAIN_SHADER := preload("rain.gdshader")
const COUNT := 5800

@export_node_path("Node3D") var field_path: NodePath
@export_node_path("Node3D") var listener_path: NodePath
@export_node_path("WorldEnvironment") var environment_path: NodePath
@export var rivers: Array[NodePath] = []
@export var waterfalls: Array[NodePath] = []
@export_range(0.,1.) var target_rain := 0.0
@export_range(0.,1.) var initial_water := 0.0
@export_range(0.1,60.) var transition_seconds := 4.0
@export_range(1.,300.) var soak_seconds := 14.0
@export_range(1.,600.) var dry_seconds := 65.0
@export_range(0.,0.12,0.001) var added_fog := 0.026
@export var wind := Vector2(1.8,0.5)
@export_range(-60.,0.) var volume_db := -7.0
@export var sound_enabled := true
@export var outdoor_sound: AudioStream
@export var sheltered_sound: AudioStream

var intensity := 0.0
var surface_water := 0.0
var exposure := 1.0
var covered:=false
var elapsed := 0.0
var _drift := Vector2.ZERO
var _field: Node3D
var _listener: Node3D
var _world: WorldEnvironment
var _original: Environment
var _fog: Environment
var _streams: Array[AudioStreamPlayer] = []
var _rain := MultiMeshInstance3D.new()
var _material := ShaderMaterial.new()
var _channels: Array[Node] = []

func _ready() -> void:
	surface_water = clampf(initial_water,0.,1.)
	_field = get_node_or_null(field_path) as Node3D
	_listener = get_node_or_null(listener_path) as Node3D
	_world = get_node_or_null(environment_path) as WorldEnvironment
	for path in rivers + waterfalls:
		var river := get_node_or_null(path)
		if river and river.has_method("set_rain") and not _channels.has(river):
			_channels.append(river)
	if _world and _world.environment:
		_original = _world.environment
		_fog = _original.duplicate()
		_world.environment = _fog
	_build_rain()
	if _field and _field.has_method("set_surface_water") and _field.has_signal("baked"):
		_field.connect("baked",_bind_field)
		_bind_field()
	else:
		_field = null
	_sound(outdoor_sound,"rain")
	_sound(sheltered_sound,"eaves")
	advance(0.0)

func _build_rain() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4732
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = QuadMesh.new()
	batch.instance_count = COUNT
	batch.custom_aabb = AABB(Vector3(-15,-10,-15),Vector3(30,20,30))
	for i in COUNT:
		batch.set_instance_transform(i,Transform3D.IDENTITY)
		batch.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	_material.shader = RAIN_SHADER
	_rain.material_override = _material
	_rain.multimesh = batch
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.top_level = true
	add_child(_rain,false,Node.INTERNAL_MODE_BACK)

func _bind_field() -> void:
	_material.set_shader_parameter("shelter",_field.weather_texture)
	_material.set_shader_parameter("extent",_field.extent)
	_material.set_shader_parameter("field_inverse",_field.global_transform.affine_inverse())

func _sound(custom: AudioStream, id: String) -> void:
	var player := AudioStreamPlayer.new()
	add_child(player,false,Node.INTERNAL_MODE_BACK)
	_streams.append(player)
	var stream := custom
	if not stream:
		stream = load("res://addons/weather_system/"+id+".ogg")
	if stream is AudioStreamOggVorbis and not stream.loop:
		stream = stream.duplicate()
		stream.loop = true
	player.stream = stream
	player.volume_db = -80.

func _process(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	elapsed += delta
	_drift = (_drift+wind*delta).posmod(28.0)
	intensity = move_toward(intensity,clampf(target_rain,0.,1.),delta/maxf(transition_seconds,0.1))
	var duration := soak_seconds if intensity>surface_water else dry_seconds
	surface_water = move_toward(surface_water,intensity,delta/maxf(duration,0.1))
	var camera := get_viewport().get_camera_3d()
	if camera:
		_rain.global_position = camera.global_position
	var pos := _listener.global_position if is_instance_valid(_listener) else _rain.global_position
	var outside := 1.0
	if is_instance_valid(_field):
		_field.set_surface_water(surface_water)
		_field.set_rainfall(intensity,elapsed)
		outside = _field.exposure_world(pos)
	else:
		_material.set_shader_parameter("extent",0.)
	if covered:outside=0.
	exposure = lerpf(exposure,outside,1.-exp(-delta*4.))
	_rain.visible = not covered and intensity > 0.001 and camera != null
	_rain.multimesh.visible_instance_count = roundi(COUNT*intensity)
	_material.set_shader_parameter("strength",sqrt(intensity))
	_material.set_shader_parameter("clock_s",elapsed)
	_material.set_shader_parameter("wind",wind)
	_material.set_shader_parameter("drift",_drift)
	for channel in _channels:
		if is_instance_valid(channel):
			channel.set_rain(intensity,elapsed)
	if _fog:
		_fog.fog_enabled = _original.fog_enabled or intensity*added_fog>0.
		var base := _original.fog_density if _original.fog_enabled else 0.0
		_fog.fog_density = base+added_fog*intensity
	for i in _streams.size():
		var player := _streams[i]
		var weight := sqrt(exposure) if i==0 else sqrt(1.-exposure)*0.42
		player.volume_db = maxf(-80.,volume_db+linear_to_db(maxf(0.0001,intensity*weight)))
		if sound_enabled and intensity>0.001:
			if not player.playing and player.stream:
				player.play()
		elif player.playing:
			player.stop()

func _exit_tree() -> void:
	for player in _streams:
		player.stop()
		player.stream = null
	if is_instance_valid(_world) and _world.environment == _fog:
		_world.environment = _original
	if is_instance_valid(_field):
		_field.set_surface_water(-1.)
		_field.set_rainfall(0.,0.)
		if _field.is_connected("baked",_bind_field):
			_field.disconnect("baked",_bind_field)
	for channel in _channels:
		if is_instance_valid(channel):
			channel.set_rain(0.,0.)
