extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://scenes/systems/game.tscn").instantiate()
	g.automatic="user://test-session-"+str(OS.get_process_id())
	g.manual_slot=g.automatic+"-manual"
	root.add_child(g)
	assert(paused and g.overlay.visible)
	await g.start("")
	for i in 15:await physics_frame
	assert(not paused and g.town.player.allow_views)
	g.town.state.memory.passengers=true
	g.menu()
	g.manual()
	assert(FileAccess.file_exists(g.manual_slot))
	g.play()
	var e=InputEventKey.new()
	e.physical_keycode=KEY_R
	e.pressed=true
	root.push_input(e)
	assert(paused and g.town.state.memory.has("passengers"))
	g.menu()
	g.leave()
	await process_frame
	assert(not g.active and FileAccess.file_exists(g.automatic))
	await g.start(g.automatic)
	assert(g.active and g.town.state.memory.has("passengers"))
	g.discard()
	g.queue_free()
	paused=false
	for i in 10:await process_frame
	for slot in ["","-manual"]:
		for suffix in ["",".bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test-session-"+str(OS.get_process_id())+slot+suffix))
	OS.delay_msec(600)
	print("PASS title, pause, manual save, restart confirmation and continue")
	quit()
