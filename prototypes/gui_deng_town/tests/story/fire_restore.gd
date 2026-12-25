extends SceneTree

func _initialize():call_deferred("run")

func run():
	var town=preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 6:await physics_frame
	town.set_physics_process(false)
	var s=town.survival
	town.clock.hour=21.
	town.set_apparitions_night(true)
	var path="user://loans-roundtrip.bin"
	for id in ["keeper","pane"]:
		s.fires.cancel(false)
		assert(s.fires.answer(id,true,2.,true))
		s.room.answered(town,id)
	s.room.update(town,.2)
	assert(s.room.warmth.visible and s.room.glint.visible)
	assert(town.save_game(path)==OK)
	s.fires.recall()
	s.room.update(town,.2)
	assert(not s.room.warmth.visible and not s.room.glint.visible and s.room.door.visible)
	assert(town.load_game(path))
	assert(s.fires.count==1 and s.fires.loans==["keeper","pane"])
	var save=preload("res://addons/story_runtime/state.gd").new()
	assert(save.load_game(path))
	save.run.survival.loans=["keeper","promise"]
	assert(save.save_game(path)==OK and not town.load_game(path) and s.fires.count==1)
	town.clock.hour=6.
	town.on_phase_changed(false)
	s.room.update(town,.2)
	assert(s.fires.count==3 and s.fires.loans.is_empty() and not s.room.door.visible)
	assert(s.room.stage(town)==2)
	s.fires.cancel(false)
	assert(s.fires.answer("keeper",true,2.,true))
	s.perish(town)
	assert(s.fires.count==3 and s.fires.loans.is_empty() and s.room.stage(town)==2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	town.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("PASS loan restore, refusal, dawn, rebirth")
	quit()
