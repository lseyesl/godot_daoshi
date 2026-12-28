extends RefCounted
## Resume stable milestones at the gate. Never serialize presentation nodes.
const State=preload("res://addons/story_runtime/state.gd")

static func busy(town) -> bool:
	return town.exploration.rite.active() or town.inner.age>=0. or town.inner.lowering>0.

## Autosave compares the same milestones as the disk format. Continuous clock
## movement is sampled only on writes, not treated as a change every second.
static func milestones(town) -> Dictionary:
	var rite=town.exploration.rite
	return {"stage":int(rite.stage),"visited":rite.visited,"hill":rite.hill,
		"armed":town.inner.armed,"rub":town.inner.imprint}

static func write(town,path:String) -> Error:
	if busy(town):return ERR_BUSY
	var save:Dictionary=town.state.snapshot()
	save.run.origin_scene=town.scene_file_path
	if town.survival:save.run.survival=town.survival.fires.snapshot()
	save.run.progress=milestones(town)
	save.run.progress.hour=town.clock.hour
	return State.write_snapshot(path,save)

static func valid(town,save:State) -> bool:
	# Untagged legacy slots are only read by the original F6 tools.
	var source=save.run.get("origin_scene","" if town.has_meta("campaign") else town.scene_file_path)
	if not source is String or source!=town.scene_file_path:return false
	if town.has_meta("campaign") and not town.witnesses.valid(save):return false
	if save.permanent.has("thread_sent") and (not save.permanent.thread_sent is bool or not save.permanent.thread_sent):return false
	if town.has_meta("campaign") and save.run.has("thread") and not preload("res://scripts/episodes/red_thread/strand.gd").valid(save.run.thread):return false
	if not preload("res://scripts/episodes/fourth_room/memory.gd").valid(save.memory):return false
	if not preload("res://scripts/runtime/survival.gd").valid(save):return false
	for key in ["extra_step_day","extra_step_night"]:
		if save.run.has(key) and (not save.run[key] is bool or not save.run[key]):return false
	if not town.episodes.valid(save.run.get("episodes",{})):return false
	if not town.dwellings.valid(save.run.get("houses",{})):return false
	var scares=save.run.get("house_events",{})
	if not scares is Dictionary:return false
	for lot in scares:
		if not lot is int or not town.dwellings.homes.has(lot) or not scares[lot] is bool or not scares[lot]:return false
	if not town.dwellings.departures.valid(save.run.get("departure_traces",{})):return false
	var data=save.run.get("progress")
	if not data is Dictionary or not data.has_all(["hour","stage","visited","hill","armed","rub"]):return false
	if typeof(data.hour)!=TYPE_FLOAT or not is_finite(data.hour) or data.hour<0. or data.hour>=24.:return false
	for flag in [data.visited,data.hill,data.armed,save.run.get("lamp",false),save.run.get("arrived",false)]:
		if not flag is bool:return false
	var cycle=save.memory.get("cycle",0)
	if not cycle is int or cycle<0:return false
	if not town.passage.valid(town,save):return false
	if save.memory.get("imprint","") not in ["","names","words"] or data.rub not in ["","names","words"]:return false
	var items=save.run.get("items",{})
	if not items is Dictionary or not town.item_nodes.has_all(items.keys()):return false
	for value in items.values():
		if not value is bool or not value:return false
	var stages=town.exploration.rite.Stage
	if not data.stage is int or data.stage not in [stages.READY,stages.RELEASED,stages.TAKEN]:return false
	if save.run.get("lamp",false):
		if not town.quest.ready(items):return false
	elif data.stage!=stages.READY:return false
	if (data.visited or data.armed) and data.stage!=stages.TAKEN:return false
	if data.armed and not data.visited and not town.quest.optional_goals.has("ferry"):return false
	return data.armed or data.rub==""

static func read(town,path:String) -> bool:
	if busy(town):return false
	var save:=State.new()
	if not save.load_game(path) or not valid(town,save):return false
	var inner=town.inner
	var rite=town.exploration.rite
	inner.return_to_gate(town,true)
	town.state.restore(save.snapshot())
	town.state.run.erase("origin_scene")
	town.dwellings.restore(town)
	var data=town.state.run.progress
	town.state.run.erase("progress")
	inner.memory=town.state.memory.get("imprint","")
	var bridge=town.exploration.bridge
	bridge.remember(town)
	for key in town.item_nodes:town.item_nodes[key].visible=not town.found.has(key)
	if town.ritual_done:
		town.mount_lamp()
		rite.turn(data.hill)
	rite.stage=data.stage
	rite.visited=data.visited
	rite.seal.visible=rite.released()
	rite.token.global_position=rite.drop
	rite.token.visible=rite.stage==rite.Stage.RELEASED
	inner.armed=data.armed
	inner.imprint=data.rub
	inner.cord.visible=data.armed
	inner.cord.global_position=inner.EAST
	inner.tags.visible=data.rub==""
	inner.mallet.visible=data.armed
	town.clock.hour=data.hour
	town.set_apparitions_night(false)
	town.set_apparitions_night(town.clock.is_night())
	if town.survival:town.survival.restore(town)
	town.refresh_journal()
	return true
