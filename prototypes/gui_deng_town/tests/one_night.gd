extends SceneTree

var failures:=0

func check(value:bool,reason:String):
	if not value:
		failures+=1
		push_error(reason)

func tap(code:int,pad:=false):
	for pressed in [true,false]:
		var event
		if pad:
			event=InputEventJoypadButton.new()
			event.button_index=code
		else:
			event=InputEventKey.new()
			event.keycode=code
		event.pressed=pressed
		Input.parse_input_event(event)
		await process_frame

func _initialize():call_deferred("run")

func run():
	var t=preload("res://scenes/one_night.tscn").instantiate()
	root.add_child(t)
	for i in 6:await physics_frame
	await tap(KEY_J)
	check(paused and t.book.visible and t.book.pages.size()==1,"invitation")
	var time=t.clock.hour
	await tap(KEY_RIGHT)
	check(time==t.clock.hour and t.book.index==0,"pause while reading")
	await tap(KEY_ESCAPE)
	check(not paused and not t.book.visible,"close")
	t.set_physics_process(false)
	t.player.playback_enabled=false
	t.player.position=Vector3(.65,.14,-8.5)
	t.arrived=true
	t.advance_time(3000.)
	check(is_equal_approx(t.clock.hour,t.chapter.daylight_limit),"daylight limit")
	t.interact("letter")
	t.advance_time(.01)
	check(not t.tea.steam.visible,"cold tea")
	check(not t.innkeeper.figure.visible,"keeper waits for drum")
	t.interact("old_lantern")
	t.advance_time(.01)
	check(t.tea.steam.visible,"steam after second clue")
	check(not t.request_interaction("dusk"),"missing evidence")
	t.interact("ledger")
	check(t.echo_time<0.,"premature footsteps")
	await tap(JOY_BUTTON_Y,true)
	check(paused and t.book.pages[t.book.index].id=="ledger","latest evidence")
	var page=t.book.index
	await tap(JOY_BUTTON_DPAD_RIGHT,true)
	check(t.book.index==(page+1)%4 and not t.request_interaction("dusk"),"page turn")
	await tap(JOY_BUTTON_Y,true)
	check(not paused and t.candidate().selected=="dusk","inn threshold")
	var home=t.innkeeper.global_position
	check(t.request_interaction("dusk") and t.pending_exchange,"dusk trigger")
	check(t.save_game("user://busy_chapter.save")==ERR_BUSY,"busy save")
	t.advance_time(.01)
	check(not t.tea.steam.visible,"tea at dusk")
	check(not t.innkeeper.figure.visible,"keeper waits for drum")
	t.player.position=Vector3(2,.14,-16)
	t.player.camera.global_position=Vector3(2,1.6,-17)
	t.player.camera.look_at(Vector3(2,1.5,-20))
	var distance:=0.
	for i in 400:
		if i==108:
			check(not t.encounter.chasing,"looking away")
			t.player.camera.look_at(t.innkeeper.global_position+Vector3.UP*1.5)
			distance=t.innkeeper.global_position.distance_to(t.player.global_position)
		if i==117:
			check(t.encounter.chasing and t.innkeeper.global_position.distance_to(t.player.global_position)<distance-.4,"look back approach")
		if i==65:check(t.innkeeper.figure.visible and t.innkeeper.global_position.distance_to(home)>10. and t.innkeeper.visual.current=="walk","emerge from inn")
		t.advance_time(.1)
		t.exploration.advance(t,.1)
	check(t.state.run.get("greeted",false) and not t.exchange.active and t.clock.is_night(),"complete greeting")
	check(not t.encounter.active and t.innkeeper.global_position.is_equal_approx(home),"return to hook")
	t.queue_free()
	await process_frame
	OS.delay_msec(350)
	print("One night failures ",failures)
	quit(int(failures>0))
