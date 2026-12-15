extends SceneTree
var failures := 0
func check(ok:bool,label:String):
	if not ok:
		failures+=1
		push_error(label)
func _initialize():call_deferred("run")
func run():
	var state := preload("res://addons/story_runtime/state.gd").new()
	state.run.key = "run"
	state.temporary.key = "event"
	state.permanent.key = "kept"
	state.memory.key = "hint"
	var file := "user://story_probe_%d.bin"%OS.get_process_id()
	check(state.save_game(file)==OK,"save")
	state.reset_cycle()
	check(state.run.is_empty() and state.temporary.is_empty() and state.memory.cycle==1 and state.permanent.key=="kept","scope")
	check(state.load_game(file) and state.run.key=="run" and state.temporary.is_empty(),"load")
	check(not state.restore({"version":99}) and state.run.key=="run","bad version")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	var t=preload("res://scenes/main.tscn").instantiate()
	root.add_child(t)
	for i in 6:await physics_frame
	t.set_physics_process(false)
	t.player.playback_enabled=false
	var worker=t.actors.actor("FerryWorker")
	worker.name="Renamed"
	check(t.actors.actor("FerryWorker")==worker,"actor id independent of node name")
	check(not t.request_interaction("ledger"),"no remote input")
	var pick=t.Interaction.new()
	pick.offer("clue","inspect",10,.5)
	pick.offer("token","pick up",30,1.)
	check(pick.selected=="token" and pick.hint=="pick up","prompt arbitration")
	t.markers.position.x+=.5
	t.player.position=Vector3(3.7,.14,-22.6)
	for key in t.ITEMS:t.interact(key)
	t.advance_echo(7.)
	t.interact(t.choose_target())
	check(t.hanging_lantern.global_position.distance_to(t.anchors.point("bridge.hook"))<.001,"moving hook")
	var socket=t.lantern_prop.point("cord")
	check(socket.distance_to(t.hanging_lantern.to_global(Vector3(-.09,-.32,0)))<.001,"cord socket")
	t.hanging_lantern.set_meta("story_dynamic",true)
	check(t.Prop.dynamic(t.hanging_lantern.get_child(0)),"dynamic prop opt out")
	t.clock.starting_hour=21.
	t.inner.return_to_gate(t)
	check(t.clock.is_night() and t.innkeeper.night_active and t.apparitions.get_child(0).night_active,"night reset")
	t.free()
	await process_frame
	OS.delay_msec(350)
	print("Story runtime failures ",failures)
	quit(int(failures>0))
