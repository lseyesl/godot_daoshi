extends Node3D
## A night-only sighting with no physics body or player lock.

const AUDIO := preload("res://scripts/town_audio.gd")
const ARRIVAL := preload("res://assets/foley/spirit-in.ogg")
const DEPARTURE := preload("res://assets/foley/spirit-out.ogg")
const SPECTRAL := preload("res://assets/apparition.gdshader")
const FADE_IN := .8
const FADE_OUT := 1.45

@export_enum("neutral", "doubt", "grief", "fear", "anger", "uncanny") var arrival_pose: String = "neutral"
@export_enum("neutral", "doubt", "grief", "fear", "anger", "uncanny") var departure_pose: String = "neutral"
var expression

@export var figure_path: NodePath = ^"Figure"
@export var signature_sound: AudioStream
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
var initial_transform: Transform3D
var night_active := false
var accent_energy := 0.0
@onready var visual = figure.get_node_or_null("Model")
var manifestation := 0.
var manifestation_audio: AudioStreamPlayer3D
var signature_audio: AudioStreamPlayer3D

func _ready() -> void:
	initial_transform = figure.transform
	manifestation_audio = AUDIO.emitter(figure, "ManifestationSound", Vector3.UP * sight_height, radius + 5., 3.5)
	manifestation_audio.volume_db = -11.
	signature_audio = AUDIO.emitter(figure, "SignatureSound", Vector3.UP * sight_height * .72, radius + 3., 3.)
	signature_audio.stream = signature_sound
	signature_audio.volume_db = -12.
	if visual:visual.replaced.connect(_bind_visual)
	if accent:accent_energy = accent.light_energy
	_bind_visual()
	apply_visibility(false)

func _bind_visual():
	if expression:
		expression.free()
		expression = null
	if visual and visual.skin and (arrival_pose != "neutral" or departure_pose != "neutral"):
		var face = visual.skin.find_child("SpiritFace", true, false)
		if face:
			var driver = preload("res://scripts/characters/innkeeper_expressions.gd").new()
			if driver.bind(face):
				expression = driver
				add_child(driver)
				# Use the sighting clock so off-screen and paused actors stay still.
				driver.set_process(false)
			else:
				driver.free()
				push_warning("Incomplete expression channels on " + name)
	pigments.clear()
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
	set_manifestation(manifestation)

func set_night_active(active: bool) -> void:
	if night_active == active:
		return
	night_active = active
	age = 0.0
	started = false
	seen = false
	figure.transform = initial_transform
	if visual:visual.stop_action()
	manifestation_audio.stop()
	signature_audio.stop()
	apply_visibility(active and persistent)

func apply_visibility(shown: bool) -> void:
	if not shown and expression:expression.reset()
	figure.visible = shown
	if accent:
		accent.visible = shown
	set_manifestation(1.0 if shown else 0.0)

func advance(player_position: Vector3, camera: Camera3D, delta: float) -> void:
	if not night_active or seen:
		return
	if persistent:
		if not started and can_be_seen(player_position, camera):
			started = true
			play_arrival()
		return
	if not started:
		if not can_be_seen(player_position, camera):
			return
		started = true
		figure.show()
		play_arrival()
		if accent:
			accent.show()
		if visual:visual.play_action("appear",0.,.51,true)
	var previous_age := age
	age += delta
	var duration := FADE_IN + dwell + FADE_OUT
	if age >= duration:
		seen = true
		if visual:visual.stop_action()
		apply_visibility(false)
		return
	if expression:
		var leaving := age >= FADE_IN + dwell * .68
		var mood := departure_pose if leaving else arrival_pose
		if expression.active != mood:
			expression.set_expression(mood, .58 if leaving else .67, .65)
		expression.advance(delta)
	if previous_age < FADE_IN + dwell and age >= FADE_IN + dwell:
		manifestation_audio.stream = DEPARTURE
		manifestation_audio.play()
	var amount := smoothstep(0.0, FADE_IN, age) * (1.0 - smoothstep(FADE_IN + dwell, duration, age))
	var travel := smoothstep(FADE_IN * .4, duration - .25, age)
	figure.position = initial_transform.origin + drift * travel + Vector3.UP * sin(age * 2.7) * hover
	var initial_rotation := initial_transform.basis.get_euler()
	figure.rotation.y = initial_rotation.y + turn * travel
	figure.rotation.z = initial_rotation.z + sin(age * 1.71) * sway
	set_manifestation(amount)

func play_arrival() -> void:
	manifestation_audio.stream = ARRIVAL
	manifestation_audio.play()
	if signature_audio.stream:
		signature_audio.play()


func set_manifestation(amount: float) -> void:
	manifestation = amount
	for pigment in pigments:
		pigment.set_shader_parameter("manifestation", amount)
	if accent:
		accent.light_energy = accent_energy * amount
		accent.position = figure.position + Vector3.UP * sight_height + light_offset

func can_be_seen(player_position: Vector3, camera: Camera3D) -> bool:
	if global_position.distance_squared_to(player_position) > radius * radius:
		return false
	# A door jamb can hide the face while the shoulder is still visible.
	var side=camera.global_basis.x*.23
	var center=global_position+Vector3.UP*sight_height
	if visual and visual.socket_index("head")>=0:
		center=visual.socket_transform("head").origin
		side=camera.global_basis.x*clampf(visual.metrics.width*.8,.10,.38)
	for point in [center,center+side-Vector3.UP*.24,center-side-Vector3.UP*.24,center-Vector3.UP*.64]:
		if not camera.is_position_in_frustum(point):continue
		var ray=PhysicsRayQueryParameters3D.create(camera.global_position,point,1)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return true
	return false
