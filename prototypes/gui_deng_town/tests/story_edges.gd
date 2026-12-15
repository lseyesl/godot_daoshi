extends SceneTree
var failures:=0
func check(value:bool,reason:String):
	if not value:
		failures+=1
		push_error(reason)
func _initialize():call_deferred("run")
func run():
	var t=preload("res://scenes/main.tscn").instantiate()
	root.add_child(t)
	for i in 6:await physics_frame
	for opening in [true,false]:
		for pressed in [true,false]:
			var guide_key:=InputEventKey.new()
			guide_key.keycode=KEY_F1
			guide_key.pressed=pressed
			Input.parse_input_event(guide_key)
			await process_frame
		check(t.field_guide.opened==opening and paused==opening and not t.field_guide.chapter,"free roam help toggle")
	t.set_physics_process(false)
	t.player.playback_enabled=false
	t.player.position=Vector3(3.7,.14,-22.6)
	t.arrived=true
	check(not t.request_interaction("hook") and not t.ritual_done,"blocked hook reported success")
	var q=t.quest.duplicate(true)
	q.goals[2].needs=["arrived"]
	check(not preload("res://story/validate.gd").check(q,t.cues).is_empty(),"lamp permits missing clues")
	var c=t.cues.duplicate(true)
	c.tracks.bridge[1].at=3.65
	check(not preload("res://story/validate.gd").check(t.quest,c).is_empty(),"zero-length wrong turn caption")
	for item in t.ITEMS:t.interact(item)
	t.advance_echo(7.)
	t.interact("hook")
	check(not t.request_interaction("ring"),"daytime ring reported success")
	t.clock.hour=22.
	t.set_apparitions_night(true)
	var d=t.exploration
	d.rite.turn(true)
	t.interact("ring")
	d.advance(t,6.2)
	check(d.rite.released(),"keeper not released")
	d.active_ghost=t.actors.actor("FerryWorker")
	t.clock.hour=6.
	t.set_apparitions_night(false)
	check(d.active_ghost==null,"stale sighting after dawn")
	var file="user://edges_%s.bin"%OS.get_process_id()
	var invalid=preload("res://addons/story_runtime/state.gd").new()
	t.save_game(file)
	invalid.load_game(file)
	invalid.run.items.letter=1
	invalid.save_game(file)
	check(not t.load_game(file) and d.rite.released(),"non-boolean inventory")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.queue_free()
	await process_frame
	OS.delay_msec(350)
	print("Story edge failures ",failures)
	quit(int(failures>0))
