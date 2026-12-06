extends Node3D

@export var water_surface: ShaderMaterial

@onready var lanterns: Array[OmniLight3D] = [$TrailheadLight, $CreekLight, $LandingLight]
@onready var ambience: Array[AudioStreamPlayer3D] = [$CreekCurrent, $BambooWind]
var steady_energy: Array[float] = []
var flicker_time := 0.0

func _ready() -> void:
	for lantern in lanterns:
		steady_energy.append(lantern.light_energy)
	for sound in ambience:
		var loop := sound.stream.duplicate() as AudioStreamWAV
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
		sound.stream = loop
	for model: MeshInstance3D in $Landscape.find_children("*", "MeshInstance3D", true, false):
		if model.name == &"CreekWater":
			model.material_override = water_surface
		elif model.name.begins_with("Ground_") or model.name.begins_with("Collision_"):
			add_surface_collision(model)
			if model.name.begins_with("Collision_"):
				model.hide()

func update_ambience(listener_position: Vector3) -> void:
	for sound in ambience:
		var within_range := sound.global_position.distance_squared_to(listener_position) < sound.max_distance ** 2.0
		if within_range and not sound.playing:
			sound.play()
		elif not within_range and sound.playing:
			sound.stop()

func _exit_tree() -> void:
	for sound in ambience:
		sound.stop()

func _process(delta: float) -> void:
	flicker_time = fmod(flicker_time + delta, TAU * 100.0)
	for index in lanterns.size():
		var phase := flicker_time + index * 1.47
		var wavering := .05 * sin(phase * 3.2) + .035 * sin(phase * 8.8 + 1.1)
		lanterns[index].light_energy = steady_energy[index] * (1.0 + wavering)

func add_surface_collision(model: MeshInstance3D) -> void:
	var surface := model.mesh.create_trimesh_shape()
	surface.backface_collision = true
	var collider := CollisionShape3D.new()
	collider.shape = surface
	var body := StaticBody3D.new()
	body.name = "WorldCollision"
	body.collision_mask = 0
	model.add_child(body)
	body.add_child(collider)
