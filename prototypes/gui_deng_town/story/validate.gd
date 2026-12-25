extends RefCounted
## The game supplies its supported actions and required presentation contracts.
const Street=preload("res://scripts/runtime/residents.gd")
const Sequence=preload("res://addons/story_runtime/sequence.gd")
const REQUIRED=["arrived","clues","lamp","release","token","ferry","drum","rub","rope"]
const TRACKS={"hill":["speak","drop","release"],"bridge":["wrong","end"]}
const BEATS={"court":4,"bridge":7,"ledger":3}
const LINES=["ledger","ledger.again","threshold","cross","cross.words","cross.names","memory.words","memory.names","hill","wrong","keeper","drum","rub.names","rub.words","court.0","court.1","court.2","court.3"]

static func check(quest,cues) -> PackedStringArray:
	var errors:=PackedStringArray()
	if not quest or not cues:
		errors.append("Missing prologue resource")
		return errors
	errors.append_array(quest.issues())
	var ids:={}
	for entry in quest.goals:
		var id=entry.get("id","")
		ids[id]=true
		if id not in REQUIRED or str(entry.get("text","")).is_empty():errors.append("Unsupported goal or empty label "+str(id))
	for id in REQUIRED:
		if not ids.has(id):errors.append("Missing goal "+id)
	for key in quest.items:
		if key in ["hook","ring","token","drum","names","words","rope"]:errors.append("Reserved item id "+str(key))
	if not is_finite(cues.phase_lock) or cues.phase_lock<0. or not is_finite(cues.dawn_lock) or cues.dawn_lock<0.:errors.append("Invalid clock window")
	for id in LINES:
		if str(cues.lines.get(id,"")).strip_edges().is_empty():errors.append("Missing line "+id)
	for id in Street.JOBS:
		var key = Street.PREFIX+id
		if cues.line(key).strip_edges().is_empty():errors.append("Missing question "+key)
		for period in Street.PERIODS:
			if str(cues.lines.get(key+"."+period,"")).strip_edges().is_empty():
				errors.append("Missing reply "+key+"."+period)
	for id in TRACKS:
		var track=cues.tracks.get(id)
		if not track is Array or track.size()!=TRACKS[id].size() or not Sequence.new().start(track):
			errors.append("Invalid timeline "+id)
			continue
		for i in track.size():
			if i>0 and track[i].at<=track[i-1].at:errors.append("Overlapping cues "+id)
			if track[i].event!=TRACKS[id][i]:errors.append("Missing or reordered cue "+TRACKS[id][i])
	for id in BEATS:
		var times=cues.beats.get(id)
		if not times is Array or times.size()!=BEATS[id]:
			errors.append("Invalid beat count "+id)
			continue
		var last:=-1.
		for t in times:
			if typeof(t) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(t) or t<0. or t<=last:
				errors.append("Invalid beats "+id)
				break
			last=t
	if not errors.is_empty():return errors
	# Required milestones must remain locked even when every earlier fact
	# except the prerequisite is present. The ferry visit alone is optional.
	var earlier:={}
	for id in REQUIRED:
		if id in ["lamp","release","token","drum","rub","rope"]:
			for gate in {"lamp":["clues"],"release":["lamp"],"token":["release"],"drum":["token","ferry"],"rub":["drum"],"rope":["rub"]}[id]:
				var missing:=earlier.duplicate()
				missing.erase(gate)
				if quest.can_start(id,missing) and not (gate=="ferry" and quest.optional_goals.has("ferry")):
					errors.append("Missing gate %s before %s"%[gate,id])
		earlier[id]=true
	# Simulate each prefix. Some data graphs are acyclic but impossible with
	# the physical order of the available actions, e.g. a token before release.
	for visit in [false,true]:
		if not visit and not quest.optional_goals.has("ferry"):continue
		var facts:={}
		for id in REQUIRED:
			if id=="ferry" and not visit:continue
			if not quest.can_start(id,facts):errors.append("Unreachable action "+id)
			facts[id]=true
	for id in ["lamp","release","token","drum","rub","rope"]:
		if quest.can_start(id,{}):errors.append("Premature unlock "+id)
	return errors
