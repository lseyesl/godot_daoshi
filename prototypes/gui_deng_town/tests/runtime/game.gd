extends SceneTree
## With -- --xr-sim, exercise the real scene transition instead of desktop saves.
var last_tick:=0
var max_gap:=0
var updates:=0

func tick():
	var now=Time.get_ticks_usec()
	max_gap=maxi(max_gap,now-last_tick)
	last_tick=now
	updates+=1

func _initialize():call_deferred("run")
func run():
	var g=load("res://scenes/systems/game.tscn").instantiate()
	g.automatic="user://test-session-"+str(OS.get_process_id())
	g.manual_slot=g.automatic+"-manual"
	root.add_child(g)
	if "--xr-sim" in OS.get_cmdline_user_args():
		var main_path=g.Loader.MAIN
		current_scene=g
		await scene_changed
		assert(current_scene.scene_file_path==main_path and current_scene.player.xr.hands.size()==2)
		current_scene.queue_free()
		for i in 10:await process_frame
		OS.delay_msec(600)
		print("PASS XR launch and controller setup")
		quit()
		return
	assert(paused and g.overlay.visible)
	var started=Time.get_ticks_usec()
	last_tick=started
	process_frame.connect(tick)
	await g.start("")
	process_frame.disconnect(tick)
	tick()
	print("Campaign entry (ms) elapsed=", (last_tick-started)/1000., " longest gap=", max_gap/1000., " frames=", updates-1)
	assert(updates>3 and not g.loading and g.loader.pending.is_empty())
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
