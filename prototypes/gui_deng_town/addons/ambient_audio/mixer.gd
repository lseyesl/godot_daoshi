@tool
extends Node3D
const Zone := preload("zone.gd")
signal event_played(zone: Node3D)

@export_node_path("Node3D") var listener_path: NodePath
@export var automatic := true
@export_range(0.,1.,.01) var daylight := 1.
@export_range(.02,4.,.01) var fade_seconds := .42
@export var events_enabled := true
@export var event_seed := 617
@export_range(0.,90.,.1) var first_delay := 9.
@export var interval := Vector2(12.,23.)
var shelter := 0.
var zones: Array[Zone] = []
var _rng := RandomNumberGenerator.new()
var _wait := 0.
var _previous: Zone

func _ready() -> void:
	if not Engine.is_editor_hint():
		rebuild()

func rebuild() -> void:
	zones.clear()
	_rng.seed = event_seed
	_wait = first_delay
	_previous = null
	for child in get_children():
		if child is Zone:
			child.rebuild()
			zones.append(child)

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not automatic:
		return
	var listener := get_node_or_null(listener_path) as Node3D
	if not listener:
		listener = get_viewport().get_camera_3d()
	if listener:
		advance(listener.global_position,daylight,delta)
	else:
		stop_all()

func stop_all() -> void:
	for zone in zones:
		if is_instance_valid(zone):
			for voice in zone.voices:
				voice.stop()

func advance(at: Vector3, day: float, delta: float, room_weight:=0.) -> void:
	daylight = clampf(day,0.,1.)
	shelter = clampf(room_weight,0.,1.)
	for zone in zones:
		if is_instance_valid(zone) and zone.is_inside_tree() and zone.kind==Zone.Kind.ROOM:
			shelter = maxf(shelter,zone.weight(at))
	var blend := 1.-exp(-delta/maxf(.02,fade_seconds))
	if events_enabled:
		_wait -= delta
	var candidates: Array[Zone] = []
	var slot := 0 if daylight>=.5 else 1
	for zone in zones:
		if not is_instance_valid(zone) or not zone.is_inside_tree() or zone.kind==Zone.Kind.ROOM:
			continue
		var weight := zone.weight(at)
		if zone.kind==Zone.Kind.EVENT:
			if events_enabled and _wait<=0. and weight>.5 and zone.voices[slot].stream:
				candidates.append(zone)
		else:
			zone.mix_loop(shelter if zone.kind==Zone.Kind.INDOOR else weight,daylight,shelter,blend)
	if candidates.is_empty():
		return
	if candidates.size()>1 and is_instance_valid(_previous):
		candidates.erase(_previous)
	var source := candidates[_rng.randi_range(0,candidates.size()-1)]
	var voice = source.voices[slot]
	voice.pitch_scale = _rng.randf_range(.88,1.08)
	voice.volume_db = source.day_db if slot==0 else source.night_db
	voice.play()
	_previous = source
	_wait = maxf(.1,_rng.randf_range(minf(interval.x,interval.y),maxf(interval.x,interval.y)))
	event_played.emit(source)
