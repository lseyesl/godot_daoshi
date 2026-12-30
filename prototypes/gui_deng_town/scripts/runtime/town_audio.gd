extends Node3D

const BIRDS := preload("res://assets/foley/birds.ogg")
const INSECTS := preload("res://assets/foley/insects.ogg")
const LEAVES := preload("res://assets/foley/leaves.ogg")
const NIGHT_EAVES := preload("res://assets/foley/night_eaves.ogg")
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
const Mixer := preload("res://addons/ambient_audio/mixer.gd")
const Zone := preload("res://addons/ambient_audio/zone.gd")
var mixer := Mixer.new()

@onready var town: Node3D = $"../Town"
@onready var workshop: Node3D = $"../Town/Terraces/PaperLanternWorkshop"
@onready var temple: Node3D = $"../Town/TempleHillside/RuinedTemple"
@onready var prop := emitter(self, "Interaction", Vector3.ZERO, 8., 2.)
@onready var feedback := make_player("Interface")
static func emitter(parent: Node3D, label: String, offset: Vector3, range_m: float, unit_m: float) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	source.name = label
	source.position = offset
	source.max_distance = range_m
	source.unit_size = unit_m
	parent.add_child(source)
	return source

func zone(kind: int, label: String, day: AudioStream, night: AudioStream, db: float) -> Zone:
	var area := Zone.new()
	area.kind = kind
	area.name = label
	area.day_stream = day
	area.night_stream = night
	area.day_db = db
	area.night_db = db
	mixer.add_child(area,true)
	return area

func room_at(region) -> void:
	var area := zone(Zone.Kind.ROOM,"Shelter",null,null,0.)
	area.room_size=region.bounds.size
	region.follow(area,Transform3D(Basis.IDENTITY,region.bounds.get_center()))

func _ready() -> void:
	mixer.automatic = false
	var regions=get_parent().regions
	add_child(mixer)
	for key in ["inn","shop","hall"]:room_at(regions[key])
	zone(Zone.Kind.OUTDOOR,"Wildlife",BIRDS,INSECTS,-17.).night_db = -18.
	zone(Zone.Kind.OUTDOOR,"Leaves",LEAVES,LEAVES,-26.).night_db = -22.
	zone(Zone.Kind.OUTDOOR,"NightEaves",null,NIGHT_EAVES,-21.)
	zone(Zone.Kind.INDOOR,"Room",ROOM,ROOM,-23.)
	var offset := 0.
	for z: float in [-7., -22., -35.]:
		var water := zone(Zone.Kind.POINT,"River",RIVER,RIVER,-17.)
		water.position = to_local(Vector3(7.8,-.75,z))
		water.radius = 13.
		water.unit_size = 4.
		water.indoor_loss = 9.
		water.start_offset = offset
		offset += 5.
	for template in town.get_node("TempleHillside").ambience:
		var point := zone(Zone.Kind.POINT,"Hillside",template.stream,template.stream,template.volume_db)
		point.position = to_local(template.global_position)
		point.radius = template.max_distance
		point.unit_size = template.unit_size
		point.start_offset = offset
		offset += 3.
	for anchor:Node3D in [regions.inn.anchor,workshop,town.get_node("Terraces/FerryWaitingShelter"),temple.get_node("Markers/HallEntrance")]:
		var creak := zone(Zone.Kind.EVENT,"TimberCreak",CREAK,CREAK,-22.)
		creak.position = to_local(anchor.global_position + Vector3.UP * 1.15)
		for key in ["inn","shop","hall"]:
			var region=regions[key]
			if region.anchor==anchor or region.anchor.is_ancestor_of(anchor):
				region.follow(creak,region.anchor.global_transform.affine_inverse()*creak.global_transform)
		creak.unit_size = 2.3
		creak.radius = 6.
		creak.night_db = -19.
	for spec in [
		["Fog",preload("res://assets/sfx/bed_fog.ogg"),get_parent().player.spawn,18.],
		["Hall",preload("res://assets/sfx/bed_hall.ogg"),regions.hall.anchor.to_global(HALL_ROOM.get_center()),6.],
		["InnUpper",preload("res://assets/sfx/bed_inn.ogg"),regions.inn.anchor.to_global(INN_ROOM.get_center()+Vector3.UP*3.),5.]
	]:
		var bed=zone(Zone.Kind.POINT,spec[0],spec[1],spec[1],-29.)
		bed.position=to_local(spec[2])
		bed.radius=spec[3]
		bed.indoor_loss=0.
	mixer.rebuild()

func _exit_tree() -> void:
	feedback.stop()
	prop.stop()

func make_player(label: String) -> AudioStreamPlayer:
	var source := AudioStreamPlayer.new()
	source.name = label
	add_child(source)
	return source

func play_prop(at: Vector3, stream: AudioStream, gain: float) -> void:
	if not stream:return
	prop.global_position = at
	prop.stream = stream
	prop.volume_db = gain
	prop.play()

func play_feedback(stream: AudioStream) -> void:
	feedback.stream = stream
	feedback.volume_db = -22.
	feedback.play()
