extends SceneTree
func _initialize():call_deferred("run")
func run():
	var file:="user://story_run_%d.bin"%OS.get_process_id()
	var town=preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 6:await physics_frame
	town.set_physics_process(false)
	town.player.playback_enabled=false
	town.arrived=true
	town.clock.hour=22.
	town.set_apparitions_night(true)
	town.player.position=Vector3(3.7,.14,-22.6)
	for id in town.ITEMS:town.interact(id)
	town.advance_echo(7.)
	town.interact("hook")
	town.exploration.rite.turn(true)
	town.interact("ring")
	var ok:bool=town.save_game(file)==ERR_BUSY
	town.exploration.advance(town,6.2)
	town.interact("token")
	ok=ok and town.save_game(file)==OK
	town.inner.return_to_gate(town)
	ok=ok and town.load_game(file) and town.cycle==0 and town.facts().token and town.found.size()==3
	ok=ok and town.hanging_lantern.visible and not town.innkeeper.night_active and town.clock.is_night()
	ok=ok and town.exploration.rite.seal.visible and not town.exploration.rite.token.visible
	town.inner.imprint="words"
	town.inner.return_to_gate(town)
	ok=ok and town.save_game(file)==OK
	town.inner.imprint="names"
	town.inner.return_to_gate(town)
	ok=ok and town.load_game(file) and town.cycle==1 and town.inner.memory=="words" and not town.ritual_done
	var invalid=preload("res://addons/story_runtime/state.gd").new()
	invalid.save_game(file)
	ok=ok and not town.load_game(file) and town.inner.memory=="words" and town.cycle==1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	if not ok:push_error("Save and restore")
	else:print("PASS busy save guard, token milestone, night, memory, invalid snapshot rollback")
	quit(int(not ok))
