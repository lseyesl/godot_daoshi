extends SceneTree
func _initialize():call_deferred("run")
func run():
	var town=preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 8:await physics_frame
	town.set_physics_process(false)
	var s=town.survival
	var room=s.room
	town.clock.hour=20.
	town.set_apparitions_night(true)
	town.player.position=Vector3(2,.04,-21)
	assert(room.source(town,s.call_at(town))=="keeper")
	room.answered(town,"keeper")
	town.player.position=Vector3(2,0,-11.5)
	room.update(town,.1)
	assert(room.source(town,"")=="pane" and room.seam.visible and not room.door.visible)
	room.answered(town,"pane")
	room.update(town,.1)
	assert(room.door.visible)
	town.player.position=Vector3(-4.52,.01,-10.)
	assert(town.request_interaction("fourth/enter"))
	assert(town.in_guest_room())
	town.player.global_position=room.guest.to_global(Vector3(.5,.02,-1.5))
	assert(town.request_interaction("fourth/book") and room.stage(town)==3)
	assert(not town.request_interaction("fourth/book"))
	town.clock.hour=7.
	room.update(town,.1)
	assert(town.request_interaction("fourth/leave"))
	assert(not town.in_guest_room() and not room.door.visible)
	var path="user://fourth-check.bin"
	town.clock.hour=21.
	room.update(town,.01)
	assert(town.request_interaction("fourth/enter"))
	assert(town.save_game(path)==OK)
	assert(town.load_game(path) and not room.inside and not room.guest.visible)
	assert(town.player.position.distance_to(town.player.spawn)<.1)
	var invalid=preload("res://addons/story_runtime/state.gd").new()
	assert(invalid.load_game(path))
	invalid.memory.fourth_room=12
	assert(invalid.save_game(path)==OK)
	assert(not town.load_game(path) and room.stage(town)==3)
	assert(town.save_game(path)==OK)
	room.answered(town,"promise")
	assert(room.stage(town)==4)
	s.perish(town)
	assert(room.stage(town)==4 and town.inner.memory=="")
	assert(town.load_game(path) and room.stage(town)==3)
	town.inner.imprint="names"
	town.inner.return_to_gate(town)
	assert(room.stage(town)==3 and town.inner.memory=="names")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	town.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("PASS fourth room")
	quit()
