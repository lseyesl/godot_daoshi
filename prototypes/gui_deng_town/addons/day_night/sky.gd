@tool
extends Node3D
## One sky per viewport. Disable autonomous time when driven by a game clock.
@export_range(0.,24.,.01) var hour := 15.:
	set(value):
		hour = fposmod(value,24.)
		if Engine.is_editor_hint() and is_node_ready():
			apply_at(hour)
@export var autonomous := true
@export_range(1.,3600.,1.) var cycle_seconds := 360.
@export_range(0.,1.,.01) var rain := 0.:
	set(value):
		rain = clampf(value,0.,1.)
		if Engine.is_editor_hint() and is_node_ready():
			apply_at(hour)
@export var weather_path: NodePath
@export_range(0.,.1,.001) var storm_fog := .026
@export var day_sky := Color("82949b")
@export var night_sky := Color("172734")
@export var day_fog := Color("697e83")
@export var night_fog := Color("374956")
@export var day_ambient := Color("afbfc4")
@export var night_ambient := Color("9fb7c8")
@export_range(0.,2.,.01) var sun_energy := .42
@export_range(0.,1.,.01) var moon_energy := .23

var atmosphere := Environment.new()
var key := DirectionalLight3D.new()
var _material := ShaderMaterial.new()
var _world := WorldEnvironment.new()

func _init() -> void:
	_material.shader = preload("sky.gdshader")
	atmosphere.sky = Sky.new()
	atmosphere.sky.sky_material = _material
	atmosphere.sky.radiance_size = Sky.RADIANCE_SIZE_32
	atmosphere.background_mode = Environment.BG_SKY
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	atmosphere.fog_enabled = true
	atmosphere.fog_sun_scatter = 0.
	_world.environment = atmosphere
	add_child(_world,false,Node.INTERNAL_MODE_BACK)
	add_child(key,false,Node.INTERNAL_MODE_BACK)
	key.shadow_enabled = true

func _ready() -> void:
	apply_at(hour)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		apply_at(hour)
	elif autonomous:
		hour += delta*24./maxf(cycle_seconds,1.)
		apply_at(hour)

static func daylight(time: float) -> float:
	var h := fposmod(time,24.)
	return smoothstep(6.,7.2,h)*(1.-smoothstep(16.8,18.,h))

# Normalized spatial weights are supplied by the host, never world coordinates.
func apply_at(time: float, highland := 0., valley := 0., ridge := 0.) -> void:
	var h := fposmod(time,24.)
	var day := daylight(h)
	var dusk := 1.-smoothstep(.05,1.25,absf(h-17.48))
	var dawn := 1.-smoothstep(.12,1.6,absf(h-6.35))
	# Non-tool weather scripts expose no runtime state in the inspector.
	var wet := rain
	if not Engine.is_editor_hint() and not weather_path.is_empty():
		var weather := get_node_or_null(weather_path)
		if weather and "intensity" in weather:
			wet = clampf(weather.intensity,0.,1.)
	var env := atmosphere
	env.tonemap_exposure = lerpf(1.04,.68,day)
	var sky_color := night_sky.lerp(Color("192431"),highland).lerp(day_sky,day).lerp(Color("986c5b"),dusk*.72)
	env.fog_light_color = night_fog.lerp(Color("2d414a"),highland).lerp(day_fog,day).lerp(Color("865d51"),dusk*.6).lerp(Color("899994"),dawn*.66)
	env.fog_light_color = env.fog_light_color.lerp(Color("354964"),highland*(1.-day)*.55).darkened(.15*wet)
	env.fog_sky_affect = .32+.17*valley*(1.-day)
	var density := lerpf(.020,.019,highland)+.006*valley-.003*ridge
	env.fog_density = lerpf(density,.018+.003*valley,day)+dawn*.022+dusk*.005+wet*storm_fog
	env.ambient_light_color = night_ambient.lerp(Color("8ea6b6"),highland).lerp(day_ambient,day)
	env.ambient_light_energy = lerpf(lerpf(.165,.145,highland),.44,day)*(1.-.18*wet)
	key.light_color = Color("b5c6e5").lerp(Color("dfded0"),day).lerp(Color("ef9666"),dusk)
	key.light_energy = lerpf(lerpf(moon_energy,.16,highland),sun_energy,day)*(1.-.63*wet)
	# The two discs share opposite paths. One shadow caster blends across twilight.
	var phase := (h-6.)*PI/12.
	var progress := clampf((h-6.)/12.,0.,1.)
	var solar := Vector3(-lerpf(15.,58.,sin(PI*progress)),lerpf(-74.,28.,progress),0.)
	# Return to the authored moon angle at both phase boundaries and midnight.
	var arc := sin(phase*2.)*smoothstep(.0,.6,-sin(phase))
	var lunar := Vector3(-51.+6.*arc*arc,-36.+15.*arc,0.)
	key.rotation_degrees = lunar.lerp(solar,day)
	var sun := _disc(solar,sin(phase))
	var moon := _disc(lunar,-sin(phase))
	_material.set_shader_parameter("sun",sun)
	_material.set_shader_parameter("moon",moon)
	_material.set_shader_parameter("rain",wet)
	_material.set_shader_parameter("horizon",sky_color.lerp(env.fog_light_color,.62*wet))
	_material.set_shader_parameter("zenith",sky_color.darkened(.33+.13*wet))

func _disc(angles: Vector3, altitude: float) -> Vector3:
	var pitch := deg_to_rad(-angles.x)*smoothstep(0.,.31,altitude)
	var yaw := deg_to_rad(angles.y)
	return Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
