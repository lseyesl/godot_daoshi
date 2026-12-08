extends Node3D
## A short, repeatable-on-reload sighting with no physics body or player lock.

const SPECTRAL := preload("res://assets/apparition.gdshader")
const FADE_IN := .8
const FADE_OUT := 1.45

@export var figure_path: NodePath = ^"Figure"
@export var persistent := false
@export var radius := 6.0
@export var sight_height := 1.15
@export var dwell := 3.8
@export var drift := Vector3.ZERO
@export var turn := .0
@export var hover := .035
@export var tint := Color("#9ac1ce")
@export var glow := .63
@export var tint_mix := .21
@export var sway := .0
@export var light_offset := Vector3.ZERO
@export_range(0.0, 1.0) var hem_erosion := .0

@onready var figure: Node3D = get_node(figure_path)
@onready var accent := get_node_or_null("SpiritLight") as OmniLight3D
var pigments: Array[ShaderMaterial] = []
var started := false
var seen := false
var age := 0.0
var initial_yaw := 0.0
var initial_roll := 0.0
var accent_energy := 0.0
var motion: AnimationPlayer
var motion_clip := &""

func _ready() -> void:
	initial_yaw = figure.rotation.y
	initial_roll = figure.rotation.z
	var shader_by_color := {}
	for mesh: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for index in mesh.mesh.get_surface_count():
			var original := mesh.get_active_material(index) as StandardMaterial3D
			var color := original.albedo_color if original else Color("#76969b")
			var pigment_glow := glow
			if original and original.resource_name.begins_with("Amber"):
				pigment_glow = 1.52
			elif original and (original.resource_name.begins_with("Jade") or original.resource_name == "PaleFire"):
				pigment_glow = 1.72
			var texture := original.albedo_texture if original else null
			var key := [color, pigment_glow, texture]
			if not shader_by_color.has(key):
				var pigment := ShaderMaterial.new()
				pigment.shader = SPECTRAL
				pigment.set_shader_parameter("costume", color)
				if texture:
					pigment.set_shader_parameter("costume_texture", texture)
				pigment.set_shader_parameter("spectral_tint", tint)
				pigment.set_shader_parameter("hem_erosion", hem_erosion)
				pigment.set_shader_parameter("stage_floor", global_position.y)
				pigment.set_shader_parameter("glow", pigment_glow)
				pigment.set_shader_parameter("tint_mix", tint_mix)
				shader_by_color[key] = pigment
				pigments.append(pigment)
			mesh.set_surface_override_material(index, shader_by_color[key])
	var players := figure.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		motion = players[0]
		var clips := motion.get_animation_list()
		if not clips.is_empty():
			motion_clip = clips[0]
			motion.speed_scale = .51
	if accent:
		accent_energy = accent.light_energy
	if persistent:
		set_manifestation(1.0)
	else:
		figure.hide()
		if accent:
			accent.hide()

func advance(player_position: Vector3, camera: Camera3D, delta: float) -> void:
	if seen or persistent:
		return
	if not started:
		if not can_be_seen(player_position, camera):
			return
		started = true
		figure.show()
		if accent:
			accent.show()
		if not motion_clip.is_empty():
			motion.play(motion_clip)
	age += delta
	var duration := FADE_IN + dwell + FADE_OUT
	if age >= duration:
		seen = true
		figure.hide()
		if motion:
			motion.stop()
		if accent:
			accent.hide()
		return
	var amount := smoothstep(0.0, FADE_IN, age) * (1.0 - smoothstep(FADE_IN + dwell, duration, age))
	var travel := smoothstep(FADE_IN * .4, duration - .25, age)
	figure.position = drift * travel + Vector3.UP * sin(age * 2.7) * hover
	figure.rotation.y = initial_yaw + turn * travel
	figure.rotation.z = initial_roll + sin(age * 1.71) * sway
	set_manifestation(amount)

func set_manifestation(amount: float) -> void:
	for pigment in pigments:
		pigment.set_shader_parameter("manifestation", amount)
	if accent:
		accent.light_energy = accent_energy * amount
		accent.position = figure.position + Vector3.UP * sight_height + light_offset

func can_be_seen(player_position: Vector3, camera: Camera3D) -> bool:
	if global_position.distance_squared_to(player_position) > radius * radius:
		return false
	var target := global_position + Vector3.UP * sight_height
	if not camera.is_position_in_frustum(target):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, target, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()
