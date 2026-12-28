extends Node
## One controller per face. No animation tracks or global resources are modified.
# The model contract includes both sides even if a preset only uses one.
const PAIRED_CHANNELS := [
	"eyes_closed", "upper_lid_raiser", "lid_tightener", "brow_lowerer",
	"inner_brow_raiser", "outer_brow_raiser", "lip_corner_puller",
	"lip_corner_depressor", "cheek_raiser", "nose_wrinkler",
]
const PRESETS := {
	"neutral": {},
	"spent": {"eyes_closed":.37,"inner_brow_raiser":.59,"brow_lowerer":.32,"lid_tightener_r":.24,"lip_corner_depressor":.53,"jaw_drop":.22},
	"welcome": {"lip_corner_puller": .76, "cheek_raiser": .37, "jaw_drop": .12},
	"doubt": {"outer_brow_raiser_l": .96, "inner_brow_raiser_l": .52, "brow_lowerer_r": .8, "lid_tightener_r": .6, "press": .42},
	"fear": {"inner_brow_raiser": .97, "outer_brow_raiser": .85, "upper_lid_raiser": .96, "jaw_drop": .68, "lip_corner_depressor": .24},
	"grief": {"inner_brow_raiser": 1., "brow_lowerer": .24, "lip_corner_depressor": .91, "eyes_closed": .27},
	"anger": {"brow_lowerer": 1., "nose_wrinkler": .86, "upper_lid_raiser": .33, "press": .63},
	"uncanny": {"lip_corner_puller_l": .98, "lip_corner_puller_r": .47, "upper_lid_raiser": .95, "brow_lowerer": .36, "jaw_drop": .26},
}
var face: MeshInstance3D
var channels := {}
var pose := {}
var target := {}
var source := {}
var elapsed := 0.
var duration := 0.
var auto_blink := true
var next_blink := 2.7
var blink_time := 1.
var speech := 0.
var active := "neutral"

func bind(mesh: MeshInstance3D) -> bool:
	if not mesh or not mesh.mesh:
		return false
	var found := {}
	for i in mesh.get_blend_shape_count():
		found[String(mesh.mesh.get_blend_shape_name(i))] = i
	for key in PAIRED_CHANNELS:
		if not found.has(key+"_l") or not found.has(key+"_r"):
			return false
	for key in ["pucker","press","puff","jaw_drop"]:
		if not found.has(key):
			return false
	face = mesh
	channels = found
	reset()
	return true

func reset():
	active = "neutral"
	pose.clear()
	target.clear()
	source.clear()
	duration = 0.
	speech = 0.
	blink_time = 1.
	next_blink = 2.7
	advance(0.)

func set_expression(name_: String, strength := 1., seconds := .4) -> bool:
	if not PRESETS.has(name_):
		return false
	active = name_
	source = pose.duplicate()
	target = {}
	for key in PRESETS[active]:
		var value: float = PRESETS[active][key] * clampf(strength,0.,1.)
		if channels.has(key):
			target[key] = value
		else:
			for side in ["_l","_r"]:
				target[key+side] = value
	duration = maxf(0.,seconds)
	elapsed = 0.
	if duration == 0.:
		advance(0.)
	return true

## Absolute pose, omitted channels return to zero. Invalid requests are atomic.
func set_channels(weights: Dictionary, seconds := .2) -> bool:
	for key in weights:
		if not channels.has(key) or typeof(weights[key]) not in [TYPE_FLOAT, TYPE_INT]:
			return false
		if not is_finite(weights[key]) or weights[key] < 0. or weights[key] > 1.:
			return false
	active = "custom"
	source = pose.duplicate()
	target = weights.duplicate()
	elapsed = 0.
	duration = maxf(0.,seconds)
	if duration == 0.:
		advance(0.)
	return true

func speak_line(mood: String, age: float, length: float, strength := .68):
	if active != mood:
		set_expression(mood, strength, .32)
	# Text-timed approximation. Close between phrases and before the next speaker.
	var envelope := smoothstep(0., .10, age) * (1. - smoothstep(length - .28, length, age))
	var syllable := .48 + .31 * sin(age * 22.) + .21 * sin(age * 13.)
	var pause := smoothstep(-1., -.48, cos(age * 5.1))
	speech = .67 * envelope * syllable * pause

func blink():
	blink_time = 0.
	next_blink = randf_range(2.4,5.2)

func _process(delta: float):
	advance(delta)

func advance(delta: float):
	if not is_instance_valid(face):
		return
	elapsed += delta
	blink_time += delta
	next_blink -= delta
	if auto_blink and active != "uncanny" and next_blink <= 0.:
		blink()
	var closed := smoothstep(0., .075, blink_time) * (1.-smoothstep(.105,.215,blink_time))
	var mix_amount := 1. if duration == 0. else smoothstep(0.,duration,elapsed)
	var voice := clampf(speech,0.,1.)
	for channel: String in channels:
		var value := lerpf(source.get(channel,0.),target.get(channel,0.),mix_amount)
		pose[channel] = value
		if channel.begins_with("eyes_closed"):
			value = lerpf(value,1.,closed)
		elif channel.begins_with("upper_lid") or channel.begins_with("lid_tightener"):
			value *= 1.-closed
		elif channel == "jaw_drop":
			value += (1.-value)*voice*.73
		elif channel == "press":
			value *= 1.-voice
		elif channel == "pucker":
			value = maxf(value,.3 * voice)
		face.set_blend_shape_value(channels[channel],clampf(value,0.,1.))
