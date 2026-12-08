extends Node3D

const BIRDS := preload("res://assets/foley/birds.ogg")
const INSECTS := preload("res://assets/foley/insects.ogg")
const LEAVES := preload("res://assets/foley/leaves.ogg")
const ROOM := preload("res://assets/foley/room.ogg")
const RIVER := preload("res://assets/foley/river.ogg")
const CREAK := preload("res://assets/foley/creak.ogg")
const LEDGER := preload("res://assets/foley/ledger.ogg")
const LETTER := preload("res://assets/foley/letter.ogg")
const LANTERN := preload("res://assets/foley/lantern.ogg")
const HANG := preload("res://assets/foley/hang.ogg")
const BLOCKED := preload("res://assets/foley/blocked.ogg")
const RESET := preload("res://assets/foley/reset.ogg")

# Room volumes are measured relative to their scene roots.
const INN_ROOM := AABB(Vector3(-6.48, -.25, -11.43), Vector3(7.0, 2.85, 5.86))
const WORKSHOP_ROOM := AABB(Vector3(-2.57, -.25, -2.19), Vector3(5.14, 2.85, 4.38))
const HALL_ROOM := AABB(Vector3(-4.37, .24, -10.6), Vector3(8.74, 3.92, 5.16))
const SILENT := -60.0

@onready var town: Node3D = $"../Town"
@onready var workshop: Node3D = $"../Town/NightQuarter/PaperLanternWorkshop"
@onready var temple: Node3D = $"../Town/TempleHillside/RuinedTemple"
@onready var birds := make_bed("DayBirds", BIRDS)
@onready var insects := make_bed("NightInsects", INSECTS)
@onready var leaves := make_bed("Leaves", LEAVES)
@onready var room := make_bed("Room", ROOM)
@onready var prop := emitter(self, "Interaction", Vector3.ZERO, 8., 2.)
@onready var feedback := make_player("Interface")
var river: Array[AudioStreamPlayer3D] = []
var creaks: Array[AudioStreamPlayer3D] = []
var creak_wait := 9.0

static func emitter(parent: Node3D, label: String, offset: Vector3, range_m: float, unit_m: float) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	source.name = label
	source.position = offset
	source.max_distance = range_m
	source.unit_size = unit_m
	parent.add_child(source)
	return source

func _ready() -> void:
	for z: float in [-7., -22., -35.]:
		var water := emitter(self, "River", Vector3(7.8, -.75, z), 13., 4.)
		water.stream = loop_stream(RIVER)
		water.volume_db = -17.
		river.append(water)
	for anchor: Node3D in [town.get_node("Markers/sample_inn_inside"), workshop, town.get_node("NightQuarter/FerryWaitingShelter"), temple.get_node("Markers/HallEntrance")]:
		var creak := emitter(self, "TimberCreak", anchor.global_position + Vector3.UP * 1.15, 6., 2.3)
		creak.stream = CREAK
		creak.volume_db = -22
		creaks.append(creak)

func _exit_tree() -> void:
	for source in [birds, insects, leaves, room, feedback, prop]:
		source.stop()
	for source in river + creaks:
		source.stop()

func make_player(label: String) -> AudioStreamPlayer:
	var source := AudioStreamPlayer.new()
	source.name = label
	add_child(source)
	return source

func make_bed(label: String, stream: AudioStreamOggVorbis) -> AudioStreamPlayer:
	var source := make_player(label)
	source.stream = loop_stream(stream)
	source.volume_db = SILENT
	return source

func loop_stream(stream: AudioStreamOggVorbis) -> AudioStreamOggVorbis:
	var loop := stream.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	return loop

func is_sheltered(world_point: Vector3) -> bool:
	return INN_ROOM.has_point(town.to_local(world_point)) 		or WORKSHOP_ROOM.has_point(workshop.to_local(world_point)) 		or HALL_ROOM.has_point(temple.to_local(world_point))

func update_soundscape(at: Vector3, night: bool, delta: float) -> void:
	var sheltered := is_sheltered(at)
	var outdoors_db := -14. if sheltered else 0.
	fade_loop(birds, -17. + outdoors_db if not night else SILENT, delta)
	fade_loop(insects, -18. + outdoors_db if night else SILENT, delta)
	fade_loop(leaves, (-22. if night else -26.) + outdoors_db, delta)
	fade_loop(room, -23. if sheltered else SILENT, delta)
	for index in river.size():
		var water := river[index]
		var in_range := water.global_position.distance_squared_to(at) < water.max_distance ** 2
		if in_range and not water.playing:
			water.play(float(index) * 5.)
		elif not in_range and water.playing:
			water.stop()
		water.volume_db = move_toward(water.volume_db, -26. if sheltered else -17., delta * 12.)
	creak_wait -= delta
	if creak_wait > 0.:
		return
	for creak in creaks:
		if creak.global_position.distance_squared_to(at) < 19.:
			creak.pitch_scale = randf_range(.88, 1.08)
			creak.play()
			creak_wait = randf_range(12., 23.)
			return
	creak_wait = 2.

func fade_loop(source: AudioStreamPlayer, target_db: float, delta: float) -> void:
	source.volume_db = move_toward(source.volume_db, target_db, 18. * delta)
	if target_db > SILENT and not source.playing:
		source.play()
	elif source.volume_db <= SILENT and source.playing:
		source.stop()

func play_prop(at: Vector3, stream: AudioStream, gain: float) -> void:
	prop.global_position = at
	prop.stream = stream
	prop.volume_db = gain
	prop.play()

func play_feedback(stream: AudioStream) -> void:
	feedback.stream = stream
	feedback.volume_db = -22.
	feedback.play()
