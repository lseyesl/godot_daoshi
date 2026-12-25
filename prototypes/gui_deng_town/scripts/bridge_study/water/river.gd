extends Node3D
## Study only. Keep the live river material so its flow, impacts, lighting
## and rain still come from the town. No second camera or surface.
const INK = preload("river.gdshader")
var surface: ShaderMaterial
var original: Shader

func setup(town: Node) -> void:
	if surface: return
	surface = town.get_node("Valley/MainRiver/WaterSurface").material_override
	original = surface.shader
	var values := {}
	for entry in original.get_shader_uniform_list():
		values[entry.name] = surface.get_shader_parameter(entry.name)
	surface.shader = INK
	for key in values:
		if values[key] != null: surface.set_shader_parameter(key, values[key])
	set_hour(town.clock.hour)

func set_hour(hour: float) -> void:
	if not surface: return
	var warmth := 1.0 - smoothstep(0.5, 3.5, absf(absf(hour - 12.) - 5.))
	surface.set_shader_parameter("daylight", preload("res://addons/day_night/sky.gd").daylight(hour))
	surface.set_shader_parameter("warmth", warmth)

func _exit_tree() -> void:
	if surface and surface.shader == INK:
		surface.shader = original
	surface = null
