@tool
extends Node3D
## One sky per viewport. Disable autonomous time when driven by a game clock.
@export_group("时间")
@export_range(0.,24.,.01) var hour := 15.:
	set(value):
		hour = fposmod(value,24.)
		if Engine.is_editor_hint() and is_node_ready():
			apply_at(hour)
@export var autonomous := true
@export_range(1.,3600.,1.) var cycle_seconds := 360.
@export_group("天气")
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

@export_group("性能")
@export_enum("兼容 1.0","轻量","标准") var quality:=0
@export_tool_button("兼容 1.0") var legacy_button=choose.bind(0)
@export_tool_button("轻量") var lite_button=choose.bind(1)
@export_tool_button("标准") var standard_button=choose.bind(2)
@export_tool_button("恢复默认") var reset_button=restore
@export_group("云层")
@export_range(0.,1.) var coverage:=.39
@export_range(0.,2.) var density:=1.
@export_range(.01,.45) var softness:=.155
@export var wind:=Vector2(1.8,.5)
@export var cloud_color:=Color("d3d2c7")
@export_range(0,65535) var cloud_seed:=74
@export_range(.1,12.) var low_scale:=2.6
@export_range(0.,1.) var low_alpha:=1.
@export_range(-180.,180.) var low_angle:=0.
@export_range(0.,.2,.001) var low_speed:=.023
@export_range(.1,12.) var high_scale:=4.2
@export_range(0.,1.) var high_alpha:=.42
@export_range(-180.,180.) var high_angle:=32.
@export_range(0.,.2,.001) var high_speed:=.009
@export var frozen:=false
@export_range(0.,3600.,.01) var animation_time:=0.:
	set(value):
		animation_time=value
		reset_phase()
@export_tool_button("重放指定相位") var phase_button=reset_phase
@export_group("星月")
@export_range(0,65535) var star_seed:=329
@export_range(0.,1.) var star_density:=.044
@export_range(0.,2.) var star_brightness:=.67
@export_range(.1,3.) var star_size:=1.05
@export var twinkle:=true
@export_range(.2,14.) var moon_diameter:=3.6
@export_range(0.,4.) var moon_brightness:=1.25
@export_range(0.,3.) var moon_halo:=1.
@export_range(0.,1.) var moon_phase:=.5
@export_range(0.,1.) var phase_lighting:=0.
@export var moon_texture:Texture2D
@export_group("雷暴")
@export var lightning:=false:
	set(value):
		lightning=value
		if not value:cancel_flash()
@export var gentle:=true
@export_range(0.,1.) var rain_threshold:=.76
@export_range(3.,120.) var interval:=16.
@export_range(0.,3.) var strength:=1.
@export_range(.1,2.) var duration:=.62
@export var storm_seed:=428:
	set(value):
		storm_seed=value
		rng.seed=value
		wait_time=0.
@export_tool_button("单次闪电（需启用雷暴）") var strike_button=strike
@export_group("HDRI")
const MapSlot=preload("panorama.gd")
@export var hdri_enabled:=false
@export var hdri_diffuse:=true
@export var hdri_specular:=true
@export_range(0.,1.) var hdri_background:=0.
@export_range(.1,8.) var highlight_limit:=1.55
@export var morning_map:MapSlot
@export var day_map:MapSlot
@export var evening_map:MapSlot
@export var night_map:MapSlot
@export var cloudy_map:MapSlot
@export var storm_map:MapSlot
var status:="程序化"
var resident:={}
var pair_mix:=0.
var flash_left:=0.
var wait_time:=0.
var rng:=RandomNumberGenerator.new()
var last_input:=Vector4.ZERO
var original_sources:=[]
var single_preview:=false
var last_strike:=-10.
var elapsed_storm:=0.

func cancel_flash():
	flash_left=0.
	wait_time=0.
	if is_node_ready():apply_at(last_input.x,last_input.y,last_input.z,last_input.w)

func strike():
	if not lightning or quality==0 or elapsed_storm-last_strike<3.:return
	flash_left=duration
	last_strike=elapsed_storm

func storm_step(delta:float):
	elapsed_storm+=delta
	flash_left=maxf(0.,flash_left-delta)
	if single_preview:
		if flash_left<=0.:
			single_preview=false
			lightning=false
		return
	if not lightning or quality==0 or Engine.is_editor_hint():return
	if _material.get_shader_parameter("rain")<rain_threshold:
		wait_time=0.
		return
	if wait_time<=0.:wait_time=interval*rng.randf_range(1.,1.7)
	wait_time-=delta
	if wait_time<=0.:strike()

func pair(h:float)->Array:
	var before=null
	var after=null
	var left=25.
	var right=25.
	for slot in [morning_map,day_map,evening_map,night_map]:
		if not slot or not slot.available():continue
		var l=fposmod(h-slot.time,24.)
		var r=fposmod(slot.time-h,24.)
		if l<left:
			before=slot
			left=l
		if r<right:
			after=slot
			right=r
	pair_mix=smoothstep(0.,left+right,left) if left+right>0. else 0.
	return [before,after] if before else []

func update_maps(h:float,wet:float,day:float):
	var active=hdri_enabled and quality==2
	var slots=pair(h) if active else []
	var env=atmosphere
	if slots.is_empty():
		status="兼容 1.0" if not quality else "程序化"
		if hdri_enabled:status+=" · 缺少有效时段图" if active else " · HDRI 需要标准档"
		if not original_sources.is_empty():
			env.ambient_light_source=original_sources[0]
			env.reflected_light_source=original_sources[1]
			env.ambient_light_sky_contribution=original_sources[2]
			original_sources.clear()
			for i in 4:_material.set_shader_parameter("pano"+str(i),null)
			resident.clear()
			_material.set_shader_parameter("hybrid",false)
		return
	if original_sources.is_empty():
		original_sources=[env.ambient_light_source,env.reflected_light_source,env.ambient_light_sky_contribution]
	status="混合 · "+slots[0].path.get_file().get_basename()+" → "+slots[1].path.get_file().get_basename()
	var over=smoothstep(.45,.95,maxf(coverage,wet)) if cloudy_map and cloudy_map.available() else 0.
	var storm=smoothstep(.55,1.,wet) if storm_map and storm_map.available() else 0.
	slots.append(cloudy_map if over>0. else null)
	slots.append(storm_map if storm>0. else null)
	var needed:={}
	for i in slots.size():
		var slot=slots[i]
		var tex=null
		if slot:
			if not resident.has(slot.path):resident[slot.path]=load(slot.path)
			tex=resident[slot.path]
			needed[slot.path]=tex
			_material.set_shader_parameter("tune"+str(i),slot.tuning())
		if _material.get_shader_parameter("pano"+str(i))!=tex:_material.set_shader_parameter("pano"+str(i),tex)
	resident=needed
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY if hdri_diffuse else Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution=.52 if hdri_diffuse else 0.
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY if hdri_specular else Environment.REFLECTION_SOURCE_DISABLED
	_material.set_shader_parameter("weights",Vector4(pair_mix,over,storm,hdri_background))
	_material.set_shader_parameter("cap",highlight_limit)
	_material.set_shader_parameter("hybrid",true)
	_material.set_shader_parameter("map_gain",lerpf(.115,1.,day)*(1.-.56*wet))

var drift_low:=Vector2.ZERO
var drift_high:=Vector2.ZERO
var elapsed:=0.
var effective_rain:=0.
var source:="手动"
var warned:=false

func choose(level:int):
	quality=level
	notify_property_list_changed()

func restore():
	var defaults=get_script().new()
	for p in get_script().get_script_property_list():
		if p.usage & PROPERTY_USAGE_STORAGE and p.usage & PROPERTY_USAGE_EDITOR:
			set(p.name,defaults.get(p.name))
	defaults.free()
	reset_phase()
	notify_property_list_changed()

func reset_phase():
	elapsed=0.
	drift_low=Vector2.ZERO
	drift_high=Vector2.ZERO
	advance_phase(animation_time)

func weather():
	if weather_path.is_empty() or not is_inside_tree():return null
	var w=get_node_or_null(weather_path)
	if Engine.is_editor_hint() and w and w.get_script() and not w.get_script().is_tool():return null
	return w

func advance_phase(delta:float):
	var w=weather()
	var force:Vector2=w.wind if w and "wind" in w and w.wind is Vector2 else wind
	drift_low+=force.rotated(deg_to_rad(low_angle))*delta*low_speed
	drift_high+=force.rotated(deg_to_rad(high_angle))*delta*high_speed
	elapsed+=delta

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
	rng.seed=storm_seed
	reset_phase()
	apply_at(hour)

func _process(delta: float) -> void:
	storm_step(delta)
	if quality and not frozen:advance_phase(delta)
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
	last_input=Vector4(time,highland,valley,ridge)
	var h := fposmod(time,24.)
	var day := daylight(h)
	var dusk := 1.-smoothstep(.05,1.25,absf(h-17.48))
	var dawn := 1.-smoothstep(.12,1.6,absf(h-6.35))
	# Non-tool weather scripts expose no runtime state in the inspector.
	var wet := rain
	var w=weather()
	source="手动" if weather_path.is_empty() else "天气失效 · 手动"
	if w:
		if "intensity" in w and w.get("intensity")!=null:
			wet=clampf(w.intensity,0.,1.)
			source="天气系统"
		if "environment_path" in w and not w.environment_path.is_empty():
			var target=w.get_node_or_null(w.environment_path)
			if target is WorldEnvironment and (target==_world or target.environment==atmosphere) and not warned:
				push_warning("重复控制雾，请清空 WeatherSystem.environment_path")
				warned=true
	var env := atmosphere
	env.tonemap_exposure = lerpf(1.04,.68,day)
	var sky_color := night_sky.lerp(Color("192431"),highland).lerp(day_sky,day).lerp(Color("986c5b"),dusk*.72)
	env.fog_light_color = night_fog.lerp(Color("2d414a"),highland).lerp(day_fog,day).lerp(Color("865d51"),dusk*.6).lerp(Color("899994"),dawn*.66)
	env.fog_light_color = env.fog_light_color.lerp(Color("354964"),highland*(1.-day)*.55).darkened(.15*wet)
	env.fog_sky_affect = .32+.17*valley*(1.-day)
	var base_fog := lerpf(.020,.019,highland)+.006*valley-.003*ridge
	env.fog_density = lerpf(base_fog,.018+.003*valley,day)+dawn*.022+dusk*.005+wet*storm_fog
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
	effective_rain=wet
	_material.set_shader_parameter("rain",wet)
	_material.set_shader_parameter("horizon",sky_color.lerp(env.fog_light_color,.62*wet))
	_material.set_shader_parameter("zenith",sky_color.darkened(.33+.13*wet))

	_material.set_shader_parameter("quality",quality)
	if quality>0:
		key.light_energy*=1.-.24*smoothstep(.5,1.,coverage)*(1.-wet)
		var uniforms={
			"low_profile":Vector2(low_scale,low_alpha),"high_profile":Vector2(high_scale,high_alpha),
			"drift_low":drift_low,"drift_high":drift_high,"cloud_color":cloud_color,
			"cloud_amount":coverage,"cloud_density":density,"softness":softness,"seed":cloud_seed*.017,
			"stars":Vector4(star_density,star_brightness,star_size,1.-day),
			"star_seed":star_seed*.043,"twinkle":elapsed if twinkle and quality==2 else 0.,
			"twilight":maxf(dusk,dawn)}
		for k in uniforms:_material.set_shader_parameter(k,uniforms[k])

		var pulse=flash_left/duration if lightning else 0.
		var flash=strength*(.25 if gentle else 1.)*smoothstep(0.,1.,pulse)
		key.light_energy*=lerpf(1.,.5-.5*cos(moon_phase*TAU),phase_lighting*(1.-day))
		key.light_energy+=flash*.55
		env.ambient_light_energy+=flash*.38
		_material.set_shader_parameter("flash",flash)
		_material.set_shader_parameter("lunar_settings",Vector4(deg_to_rad(moon_diameter*.5),moon_brightness,moon_halo,moon_phase))
		_material.set_shader_parameter("face_texture",moon_texture)
		_material.set_shader_parameter("textured",moon_texture!=null)
	update_maps(h,wet,day)

func _disc(angles: Vector3, altitude: float) -> Vector3:
	var pitch := deg_to_rad(-angles.x)*smoothstep(0.,.31,altitude)
	var yaw := deg_to_rad(angles.y)
	return Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
