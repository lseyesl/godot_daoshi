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
	await tap(KEY_F1)
	check(paused and t.field_guide.opened and not t.using_gamepad,"keyboard guide")
	var frozen=t.clock.hour
	await tap(KEY_J)
	check(not t.book.visible and frozen==t.clock.hour,"modal input isolation")
	await tap(KEY_ESCAPE)
	check(not paused and not t.field_guide.opened and t.echo_caption.visible,"resume")
	await tap(JOY_BUTTON_START,true)
	check(paused and t.field_guide.opened and t.using_gamepad,"pad guide")
	await tap(JOY_BUTTON_B,true)
	check(not paused and not t.field_guide.opened,"pad cancel")
	await tap(KEY_J)
	check(paused and t.book.visible and t.book.pages.size()==1,"invitation")
	await tap(KEY_F1)
	check(not t.field_guide.opened and t.book.visible,"book owns pause")
	var time=t.clock.hour
	await tap(KEY_RIGHT)
	check(time==t.clock.hour and t.book.index==0,"pause while reading")
	await tap(KEY_ESCAPE)
	check(not paused and not t.book.visible,"close")
	t.set_physics_process(false)
	t.player.playback_enabled=false
	var before="user://before_hook_%s.save"%OS.get_process_id()
	var after="user://after_hook_%s.save"%OS.get_process_id()
	check(t.save_game(before)==OK,"save before bridge")
	t.player.position=Vector3(3.7,.14,-22.6)
	check(t.request_interaction("hook") and t.request_interaction("hook"),"inspect and recheck")
	await tap(JOY_BUTTON_Y,true)
	check(t.book.pages.size()==2 and t.book.pages[t.book.index].id=="scorch","unique bridge clue")
	await tap(JOY_BUTTON_Y,true)
	check(t.save_game(after)==OK and t.load_game(before),"rewind before paper")
	check(not t.state.run.has("scorch") and not t.captions.entries.has("hook_paper"),"clear scrap")
	check(t.load_game(after) and t.state.run.get("scorch",false),"restore bridge paper")
	await tap(KEY_J)
	check(t.book.pages.size()==2 and t.book.pages[1].id=="scorch","restored evidence")
	await tap(KEY_ESCAPE)
	t.interact("old_lantern")
	t.book.open(t,"scorch")
	check(t.book.pages[t.book.index].remark==t.chapter.pages.scorch.comparison,"match torn paper")
	t.book.close()
	check(t.load_game(before),"return to ledger-first path")
	for path in [before,after]:DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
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
	t.player.position=Vector3(-8.24,.14,-10.98)
	await tap(KEY_LEFT)
	check(t.yard.visible and t.state.run.get("trial_hill",false),"preview mountain")
	for i in 6:t.advance_time(.1)
	check(t.yard.beat==1 and not t.state.run.has("heard_hill"),"partial preview")
	await tap(JOY_BUTTON_DPAD_RIGHT,true)
	check(t.yard.beat==0 and not t.captions.entries.has("trial"),"cancel previous preview")
	for i in 16:t.advance_time(.1)
	check(t.state.run.get("heard_river",false) and t.yard.voices[2].position.x>0 and t.yard.voices[2].stream.resource_path.ends_with("river-light.ogg"),"river sound")
	t.book.open(t,"old_lantern")
	check(t.book.pages[t.book.index].remark==t.chapter.pages.old_lantern.remark,"no early solution")
	t.book.close()
	check(not t.state.run.get("trial_hill",true) and is_zero_approx(t.yard.turntable.rotation.y),"preview river")
	await tap(KEY_LEFT)
	for i in 16:t.advance_time(.1)
	check(t.state.run.get("heard_hill",false) and t.yard.voices[2].position.x<0 and t.yard.voices[2].stream==t.yard.HILL_STEPS[2],"hill sound")
	await tap(KEY_J)
	check(t.book.pages[t.book.index].remark.contains("第三步"),"comparison note")
	await tap(KEY_ESCAPE)
	t.player.position=Vector3(.65,.14,-8.5)
	t.advance_time(.01)
	check(t.yard.elapsed<0. and not t.captions.entries.has("trial"),"leave preview")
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
	var prev=t.innkeeper.global_position
	for point in t.encounter.path:
		var up=Vector3.UP*.85
		var ray=PhysicsRayQueryParameters3D.create(prev+up,point+up,1)
		check(t.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),"keeper route crosses wall "+str(point))
		prev=point
	check(t.save_game("user://busy_chapter.save")==ERR_BUSY,"busy save")
	t.advance_time(.01)
	check(not t.tea.steam.visible,"tea at dusk")
	check(not t.innkeeper.figure.visible,"keeper waits for drum")
	t.player.position=Vector3(-4,.14,-16)
	t.player.camera.global_position=Vector3(-4,1.6,-17)
	t.player.camera.look_at(Vector3(-4,1.5,-20))
	var distance:=0.
	for i in 400:
		if i==108:
			check(not t.encounter.chasing,"looking away")
			t.player.camera.look_at(t.innkeeper.global_position+Vector3.UP*1.5)
			distance=t.innkeeper.global_position.distance_to(t.player.global_position)
		if i==119:
			t.keeper_face._process(.4)
			check(t.keeper_face.active=="anger" and not t.exchange.active,"chase interrupts welcome")
			check(t.innkeeper.visual.current=="run","keeper runs during pursuit")
			check(t.encounter.chasing and t.echo_caption.text.contains("沈照"),"name caption while pursuing")
		if i==131:
			check(t.innkeeper.visual.socket_transform("left_hand").origin.y>1.18,"raised wrist before grab")
			check(t.choose_target()=="seal" and t.request_interaction("seal"),"seal keeper")
			check(not t.encounter.chasing and is_instance_valid(t.encounter.paper),"paper applied")
			check(t.innkeeper.global_position.distance_to(t.player.global_position)<distance-.4,"look back approach")
		if i==65:check(t.innkeeper.figure.visible and t.innkeeper.global_position.distance_to(home)>10. and t.innkeeper.visual.current=="walk","emerge from inn")
		t.advance_time(.1)
		t.exploration.advance(t,.1)
	check(t.state.run.get("greeted",false) and not t.exchange.active and t.clock.is_night(),"complete greeting")
	check(not t.encounter.active and t.innkeeper.global_position.is_equal_approx(home),"return to hook")
	# Physical wall between a reaching keeper and the player.
	var wall:=StaticBody3D.new()
	var blocker:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(3,3,.12)
	blocker.shape=box
	wall.add_child(blocker)
	t.add_child(wall)
	wall.position=Vector3(-4,1,-15.5)
	await physics_frame
	t.encounter.begin(t)
	t.encounter.elapsed=8.
	t.encounter.chasing=true
	t.innkeeper.global_position=Vector3(-4,.14,-15)
	check(not t.request_interaction("seal") and not t.encounter.clear_path(t),"wall blocks both hands")
	for i in 25:t.advance_time(.1)
	check(not t.encounter.active and not t.pending_exchange,"escape behind wall")
	wall.free()
	await physics_frame
	t.encounter.begin(t)
	t.encounter.elapsed=8.
	t.encounter.chasing=true
	t.innkeeper.global_position=Vector3(-4,.14,-15)
	t.player.orbit_yaw+=1.
	t.advance_time(.4)
	check(t.encounter.windup>0. and not t.pending_exchange,"grab warning")
	for i in 14:t.advance_time(.1)
	check(t.pending_exchange and t.encounter.active and not t.encounter.chasing and t.player.global_position.is_equal_approx(t.checkpoint.position),"caught retry")
	check(t.quest.ready(t.found) and t.player.orbit_yaw==t.checkpoint.yaw and t.clock.hour==t.checkpoint.hour and not t.ritual_done,"retry inventory and view")
	t.player.position=Vector3(3.7,.14,-22.6)
	t.player.camera.global_position=Vector3(3.7,1.5,-21.)
	t.player.camera.look_at(Vector3(3.7,1.5,-24.))
	for i in 330:
		t.advance_time(.1)
		t.exploration.advance(t,.1)
	check(not t.yard.visible and t.request_interaction("hook") and t.exploration.rite.hill,"remember yard direction")
	await tap(KEY_RIGHT)
	check(not t.exploration.rite.hill and t.request_interaction("ring"),"wrong direction")
	for i in 78:t.exploration.advance(t,.1)
	check(t.ritual_done and not t.exploration.rite.released(),"wrong direction retry")
	await tap(JOY_BUTTON_DPAD_LEFT,true)
	check(t.exploration.rite.hill and t.request_interaction("ring"),"correct direction")
	for i in 65:t.exploration.advance(t,.1)
	check(t.exploration.rite.released() and t.exploration.rite.seal.visible,"checkout")
	t.queue_free()
	await process_frame
	OS.delay_msec(350)
	print("One night failures ",failures)
	quit(int(failures>0))
