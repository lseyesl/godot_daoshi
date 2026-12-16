extends Node3D
## The same clock drives the sound cues, lighting and apparition availability.

signal phase_changed(night: bool)

const DAWN := 6.0
const DUSK := 18.0

@export_range(0.0, 24.0) var starting_hour := 16.0
@export_range(30.0, 1800.0) var cycle_seconds := 360.0

@onready var morning_bell: AudioStreamPlayer3D = $BellPavilion/Sound
@onready var evening_drum: AudioStreamPlayer3D = $DrumPavilion/Sound
@onready var hour:float = fposmod(starting_hour,24.):
	set(value):
		var before:=is_night()
		hour=fposmod(value,24.)
		if before!=is_night():cue_remaining=0.

var lock_duration:=3.62
var dawn_duration:=10.8
var cue_remaining:=0.

func begin_cue():
	cue_remaining=lock_duration if is_night() else dawn_duration

func is_night() -> bool:
	return hour < DAWN or hour >= DUSK

func daylight() -> float:
	return preload("res://addons/day_night/sky.gd").daylight(hour)

func advance(delta: float) -> void:
	var was_night := is_night()
	hour = fposmod(hour + delta * 24.0 / cycle_seconds, 24.0)
	var night := is_night()
	if night == was_night:
		return
	begin_cue()
	if night:
		morning_bell.stop()
		evening_drum.play()
	else:
		evening_drum.stop()
		morning_bell.play()
	phase_changed.emit(night)
