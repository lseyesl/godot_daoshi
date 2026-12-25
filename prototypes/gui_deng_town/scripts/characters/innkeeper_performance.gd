extends "res://scripts/characters/innkeeper_expressions.gd"
## Follow the campaign clocks. Never drive captions, quest timing or camera input.
var town
var actor
var has_exchange := false
var detail
var accumulated := 0.
var awake := false

func _ready():
	town = get_parent()
	actor = town.innkeeper
	has_exchange = "exchange" in town
	actor.visual.replaced.connect(_rebind)
	actor.figure.visibility_changed.connect(_visibility)
	_rebind()

func _rebind():
	face = null
	channels.clear()
	var skin = actor.visual.skin
	detail = skin.get_node_or_null("Detail") if skin else null
	var mesh = skin.find_child("InnkeeperFace", true, false) if skin else null
	if mesh and not bind(mesh):
		push_warning("InnkeeperFace lacks the expected expression channels")
	_visibility()

func _visibility():
	awake = is_instance_valid(face) and actor.figure.is_visible_in_tree()
	accumulated = 0.
	set_process(awake)
	if not awake and is_instance_valid(face):
		reset()

func _process(delta: float):
	if not awake or not is_instance_valid(face):return
	accumulated += delta
	if detail and accumulated < (.25 if detail.culled else detail.PERIOD[detail.level]):return
	_update_pose()
	advance(accumulated)
	accumulated = 0.

func _update_pose():
	speech = 0.
	var rite = town.exploration.rite
	if rite.active():
		if rite.stage == rite.Stage.HILL and rite.timeline.cursor > 0:
			speak_line("grief", rite.elapsed - town.cues.tracks.hill[0].at, 2.65)
			return
	elif has_exchange and town.encounter.chasing:
		speak_line("anger", town.encounter.pursuit, 1.85, .86)
		return
	elif has_exchange and town.exchange.active:
		var track = town.exchange
		if track.cursor > 0 and not track.paused:
			var cue: Dictionary = track.events[track.cursor - 1]
			if cue.has("keeper_pose"):
				speak_line(cue.keeper_pose, track.elapsed - cue.at, track.events[track.cursor].at - cue.at)
				return
	elif town.survival and town.survival.remaining > 0. and town.survival.keeper_pose != "":
		speak_line(town.survival.keeper_pose, town.survival.message_duration - town.survival.remaining, town.survival.message_duration - .65)
		return
	if active != "neutral":
		set_expression("neutral", 1., .3)
