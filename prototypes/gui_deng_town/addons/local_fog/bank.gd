@tool
extends Node3D
## Finite ellipsoid. Host owns clock and weather. No WorldEnvironment mutation.
@export_group("雾区")
@export var enabled:=true
@export var size:=Vector3(18,3,10)
@export_range(0.,1.,.001) var density:=.065
@export_range(.01,1.) var softness:=.74
@export var day_color:=Color("adc1c3")
@export var night_color:=Color("577989")
@export_range(0.,2.) var day_amount:=.36
@export_range(0.,2.) var night_amount:=1.
@export_range(0.,2.) var rain_boost:=.42
@export_range(0.,1.) var daylight:=0.
@export_range(0.,1.) var rain:=0.
@export_group("流动")
@export var wind:=Vector2(.34,.12)
@export_range(.1,30.) var scale_m:=4.8
@export_range(0.,1.) var breakup:=.77
@export_range(0,65535) var noise_seed:=78
@export var frozen:=false
@export_range(0.,3600.,.1) var phase:=0.:
	set(value):
		phase=value
		reset_phase()
@export_tool_button("重放相位") var restart=reset_phase
@export_group("性能")
@export_enum("轻量","标准") var quality:=1
@export_range(0.,10.) var clear_radius:=.35
@export_range(5.,250.) var fade_distance:=60.
var drift:=Vector2.ZERO
var volume:=MeshInstance3D.new()
var surface:=ShaderMaterial.new()

func _init():
	surface.shader=preload("bank.gdshader")
	# Circumscribe the analytic unit sphere so no fog is clipped between
	# vertices. 1 / (cos(PI/16) * cos(PI/16)) < 1.05.
	var shell:=SphereMesh.new()
	shell.radial_segments=16
	shell.rings=7
	shell.height=2.10
	shell.radius=1.05
	volume.mesh=shell
	volume.material_override=surface
	volume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	volume.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	add_child(volume,false,Node.INTERNAL_MODE_BACK)

func _ready():
	reset_phase()
	refresh()

func reset_phase():
	drift=wind*phase
	surface.set_shader_parameter("offset_m",drift)

func apply_weather(day:float,wet:float):
	daylight=clampf(day,0.,1.)
	rain=clampf(wet,0.,1.)
	refresh()

func refresh():
	volume.scale=size.abs().max(Vector3.ONE*.05)*.5
	var amount=density*lerpf(night_amount,day_amount,daylight)*(1.+rain*rain_boost)
	volume.visible=enabled and amount>.00001
	volume.visibility_range_end=fade_distance+size.length()*.5
	surface.set_shader_parameter("fog_tint",night_color.lerp(day_color,daylight))
	surface.set_shader_parameter("strength",amount)
	surface.set_shader_parameter("edge",softness)
	surface.set_shader_parameter("shape",Vector3(scale_m,breakup,noise_seed*.017))
	surface.set_shader_parameter("near_limit",clear_radius)
	surface.set_shader_parameter("far_limit",fade_distance)
	surface.set_shader_parameter("detail",quality)
	surface.set_shader_parameter("offset_m",drift)

func _process(delta:float):
	if Engine.is_editor_hint():refresh()
	if frozen or not enabled or wind.is_zero_approx():return
	drift+=delta*wind
	surface.set_shader_parameter("offset_m",drift)
