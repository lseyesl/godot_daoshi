extends Node3D
## The same clock drives the sound cues, lighting and apparition availability.

signal phase_changed(night: bool)

const DAWN := 6.0
const DUSK := 18.0

@export_range(0.0, 24.0) var starting_hour := 16.0
@export_range(30.0, 1800.0) var cycle_seconds := 360.0

@onready var morning_bell: AudioStreamPlayer3D = $BellPavilion/Sound
@onready var evening_drum: AudioStreamPlayer3D = $DrumPavilion/Sound
@onready var hour := fposmod(starting_hour, 24.0)

func is_night() -> bool:
	return hour < DAWN or hour >= DUSK

func daylight() -> float:
	return smoothstep(DAWN, 7.2, hour) * (1.0 - smoothstep(16.8, DUSK, hour))

func advance(delta: float) -> void:
	var was_night := is_night()
	hour = fposmod(hour + delta * 24.0 / cycle_seconds, 24.0)
	var night := is_night()
	if night == was_night:
		return
	if night:
		morning_bell.stop()
		evening_drum.play()
	else:
		evening_drum.stop()
		morning_bell.play()
	phase_changed.emit(night)
