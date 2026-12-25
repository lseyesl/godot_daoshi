extends Node3D
## Optional echoes. Read evidence and memories without advancing any quest.
const Resident = preload("res://scripts/characters/resident.gd")
const JOBS = {
	"scholar": { "lot":17, "focus":15, "title":"书生", "yaw":.35, "gesture":"Turn", "ritual":["Bow","Turn","Bow"],
		"wait":13., "moods":["welcome", "doubt", "grief"] },
	"physician": { "lot":9, "focus":22, "title":"郎中", "yaw":1.42, "gesture":"Reach", "ritual":["Reach","Turn","Reach"],
		"wait":10., "moods":["welcome", "doubt", "fear"] },
	"butcher": { "lot":11, "focus":11, "title":"屠夫", "yaw":-.32, "gesture":"Turn", "ritual":["Bow","Reach","Bow"],
		"wait":15., "moods":["doubt", "anger", "grief"] },
	"elder": { "lot":14, "focus":14, "title":"老妪", "yaw":-.32, "gesture":"Bow", "ritual":["Reach","Bow","Reach"],
		"wait":19., "moods":["welcome", "grief", "fear"] },
	"trader": { "lot":5, "focus":5, "title":"商贩", "yaw":1.18, "gesture":"Reach", "ritual":["Turn","Reach","Turn"],
		"wait":8., "moods":["welcome", "doubt", "fear"] },
	"embroiderer": { "lot":22, "focus":9, "title":"绣娘", "yaw":.74, "gesture":"Turn", "ritual":["Reach","Reach","Bow"],
		"wait":17., "moods":["welcome", "fear", "grief"] },
}
const PERIODS = ["dusk", "midnight", "predawn"]
const PREFIX = "street/"
const OWNER = "street_chat"
var town
var routes
var behavior
# While a resident has the doorway, keep the original state for saves.
var passages := {}
var spots := {}
var actors := {}
var pending := {}
var failed := {}
var speaker := ""
var remaining := 0.
var answering := false
var reply := ""
var mood := ""
var duration := 0.

func _ready():
	town = get_parent()
	set_meta("story_dynamic", true)
	hide()

func place():
	routes = preload("res://scripts/runtime/resident_routes.gd").new(town)
	behavior = preload("res://addons/npc_behavior/behavior.gd").new(routes)
	behavior.idle = "Trade"
	behavior.walk = "Stride"
	behavior.allow_step = pass_door
	behavior.arrived = leave_door
	for id in JOBS:
		var job = JOBS[id]
		var h = town.dwellings.homes[job.lot]
		var focus = town.dwellings.homes[job.focus].global_position
		spots[id] = routes.address(id,h,job,focus,behavior)

func investigated(lot) -> bool:
	return town.state.run.get("houses",{}).get(lot,{}).get("seen",0) != 0 \
		or town.passage.previous(town).get("seen",{}).has(lot)

func unlocked(id) -> bool:
	if investigated(JOBS[id].lot): return true
	match id:
		"scholar": return investigated(15) or town.state.run.get("items",{}).has("old_lantern")
		"butcher": return investigated(13) or town.ritual_done
		"trader": return town.exploration.rite.released()
		"physician": return investigated(22)
		"embroiderer": return investigated(9)
	return false

func reset_day(restoring := true):
	if speaker != "": finish()
	if restoring: passages.clear()
	for s in spots.values():
		behavior.reset(s)
		s.crossing = false
		s.close = false
	for actor in actors.values():
		actor.visual.set_grounding(false)
		actor.hide()
		actor.process_mode = PROCESS_MODE_DISABLED

# A time jump can catch someone in a doorway. Preserve a player-opened
# door and defer closing a borrowed one while the player occupies the swing.
func dawn():
	for lot in passages.keys():
		var h=town.dwellings.homes[lot]
		if not passages[lot] and h.opened:
			if h.obstructed(h.to_local(town.player.global_position),town.player.capsule.radius):
				continue
			h.set_open(false)
		passages.erase(lot)

func door_busy(lot):
	return passages.has(lot)

func saved_open(h):
	return passages.get(h.lot,h.opened)

func step_route(id,s,delta,hour):
	var player: Vector3 = town.player.global_position
	var h = s.home
	if s.node == -1:
		# Late evidence wakes the owner at home, never in the street.
		if hour < s.schedule.hours[0] or hour >= 26.5 or not unlocked(id): return
		behavior.start(s,"work",h.global_rotation.y+PI,1.5)
	if s.close and not s.crossing and not h.obstructed(h.to_local(player),town.player.capsule.radius):
		if h.opened: h.set_open(false)
		s.close = false
		passages.erase(h.lot)
	behavior.advance(s,hour,delta,player,id==speaker)

func pass_door(s,step) -> bool:
	var entering: bool = s.node == s.outside and step.toward == s.ramp
	var leaving: bool = s.node == s.inner and step.toward == s.sill
	if not (entering or leaving or s.crossing): return true
	var h = s.home
	if not s.crossing:
		if h.is_physics_processing() or h.obstructed(h.to_local(town.player.global_position),town.player.capsule.radius):
			return false
		s.crossing = true
		passages[h.lot] = h.opened
		if not h.opened:
			s.close = true
			h.set_open(true)
	return h.fraction >= 1.

func leave_door(s):
	if s.crossing and s.node in [s.inner,s.outside]:
		s.crossing = false
		if not s.close: passages.erase(s.home.lot)

func stream(id, distance):
	if failed.has(id): return
	if pending.has(id):
		var path = pending[id]
		match ResourceLoader.load_threaded_get_status(path):
			ResourceLoader.THREAD_LOAD_LOADED:
				var scene = ResourceLoader.load_threaded_get(path)
				pending.erase(id)
				var actor := Resident.new()
				add_child(actor)
				if not actor.setup(id, scene, true):
					actor.queue_free()
					failed[id] = true
					return
				actor.hide()
				actor.process_mode = PROCESS_MODE_DISABLED
				actor.perform("Trade", 0.)
				actor.player.seek(.53*actors.size(), true)
				actors[id] = actor
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				failed[id] = true
				pending.erase(id)
				push_error("Cannot load "+path)
	elif distance < 32.*32. and pending.is_empty():
		var path = Resident.model_path(id)
		if ResourceLoader.load_threaded_request(path) == OK:
			pending[id] = path
		else:
			failed[id] = true
			push_error("Cannot queue "+path)

func _physics_process(delta):
	var night: bool = town.arrived and town.inner.age < 0. and town.clock.is_night()
	if not night:
		if visible: reset_day(false)
		if not passages.is_empty(): dawn()
		hide()
		if not pending.is_empty():
			for id in pending.keys(): stream(id,INF)
		return
	show()
	if spots.is_empty(): place()
	if speaker != "":
		if not can_talk(speaker) or not town.captions.entries.has(OWNER) or dialogue_busy():
			finish()
		else:
			remaining -= delta
			if remaining <= 0.: advance_line()
			if answering:
				actors[speaker].driver.speak_line(mood, duration-remaining, duration, .65)
	for id in JOBS:
		var spot = spots[id]
		step_route(id, spot, delta, spot.schedule.service_hour(town.clock.hour))
		if spot.node < 0:
			if pending.has(id): stream(id,INF)
			continue
		var distance = town.player.global_position.distance_squared_to(spot.pos)
		if not actors.has(id):
			stream(id, distance)
			if not actors.has(id): continue
		var actor = actors[id]
		var returning: bool = spot.goal in [spot.work,spot.seat] and not spot.path.is_empty()
		var near: bool = distance < 25.*25. or (actor.visible and returning and distance < 55.*55.)
		if actor.visible != near:
			actor.visible = near
			actor.process_mode = PROCESS_MODE_INHERIT if near else PROCESS_MODE_DISABLED
		# Avoid rendering distant skinned outfits into every shadow cascade.
		var shadow_range := 10. if spot.get("shadows", true) else 8.
		var shadows: bool = near and distance < shadow_range*shadow_range
		if spot.get("shadows", true) != shadows:
			spot.shadows = shadows
			for mesh in actor.model.find_children("*", "MeshInstance3D", true, false):
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var animate_face: bool = near and distance < 10.*10.
		if actor.driver.is_processing() != animate_face:
			if not animate_face: actor.driver.reset()
			actor.driver.set_process(animate_face)
		actor.visual.set_grounding(animate_face)
		if not near: continue
		if animate_face and speaker != id:
			var expression = JOBS[id].moods[1] if spot.beat and spot.path.is_empty() and spot.node == spot.haunt else "neutral"
			if actor.driver.active != expression: actor.driver.set_expression(expression,.55)
		actor.global_position = spot.pos - Vector3.UP*.43*spot.sitting
		actor.rotation.y = spot.yaw
		if spot.clip == "Sit":
			if actor.player.assigned_animation != "Sit": actor.perform("Sit",0.)
			elif spot.sitting == 1. and actor.player.current_animation_position == 1.25: continue
			actor.player.seek(spot.sitting*1.25,true)
			actor.player.pause()
		elif actor.player.current_animation != spot.clip or not actor.player.is_playing():
			actor.perform(spot.clip,.22,spot.pace/actor.visual.pace("walk",0.,0.) if spot.clip == "Stride" else 1.)

func dialogue_busy() -> bool:
	for entry in town.captions.entries.values():
		if entry[0] > 8: return true
	return false

func can_talk(id) -> bool:
	var actor = actors.get(id)
	return actor != null and not spots[id].crossing and spots[id].sitting == 0. \
		and town.clock.is_night() and not town.in_guest_room() and not town.player.vessel \
		and actor.is_visible_in_tree() and town.can_inspect(
		PREFIX+id, actor.global_position+Vector3.UP*1.25)

func offer(choice, button):
	if choice.priority >= 2 or not visible: return
	if dialogue_busy(): return
	for id in actors:
		if speaker != "" and id != speaker: continue
		if can_talk(id):
			var label = "与"+JOBS[id].title+"交谈"
			if id == speaker: label = "告辞" if answering else "听答话"
			choice.offer(PREFIX+id,button+label,1,town.player.global_position.distance_to(actors[id].global_position))

func talk(key) -> bool:
	var id = key.trim_prefix(PREFIX)
	if not can_talk(id): return false
	if speaker != "":
		advance_line()
		return true
	speaker = id
	var actor = actors[id]
	spots[id].wait = 4.
	actor.perform("Trade")
	var hour:float = spots[id].schedule.service_hour(town.clock.hour)
	var period = 0 if hour < 22.5 else (2 if hour >= 27. else 1)
	reply = town.cues.line(PREFIX+id, PERIODS[period])
	mood = JOBS[id].moods[period]
	actor.driver.set_expression("welcome",.36)
	town.captions.show(OWNER,"沈照　"+town.cues.line(PREFIX+id),8)
	remaining = 2.2
	return true

func advance_line():
	if answering:
		finish()
		return
	answering = true
	duration = clampf(reply.length()*.23, 3.3, 5.8)
	remaining = duration
	actors[speaker].driver.speak_line(mood, 0., duration, .65)
	town.captions.show(OWNER,JOBS[speaker].title+"　"+reply,8)

func finish():
	var driver = actors[speaker].driver
	driver.speech = 0.
	driver.set_expression("neutral",1.,.3)
	town.captions.clear(OWNER)
	speaker = ""
	answering = false
