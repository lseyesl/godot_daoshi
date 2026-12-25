extends SceneTree
## Run the playable campaign with its own lighting, HUD, camera and answer action.
var t
var p
var k
var d
var folder := ""
var failures := 0

func _initialize():
	call_deferred("run")

func check(value: bool, label: String):
	if not value:
		push_error(label)
		failures += 1

func capture(label: String):
	print(label, " ", d.active, " jaw ", d.face.get_blend_shape_value(d.channels.jaw_drop), " ", t.survival.hint)
	if folder.is_empty():return
	for i in 2:await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(label+".png")) == OK, label)

func place(distance: float, eye: bool):
	var offset := Vector3(sin(.5), 0, cos(.5)) * distance
	p.reset_at(k.global_position + offset)
	p.orbit_yaw = .5
	p.orbit_pitch = -.07 if eye else -.16
	p.set_first_person(eye)
	p.update_camera()
	t.update_hillside_lighting()
	t.refresh_clock(0.)

func run():
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size():
		folder = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(folder)
	t = load("res://scenes/systems/campaign.tscn").instantiate()
	t.capture_mouse = false
	root.add_child(t)
	for i in 8:await physics_frame
	t.set_physics_process(false)
	t.arrived = true
	p = t.player
	p.playback_enabled = false
	k = t.innkeeper
	d = t.keeper_face
	check(d.channels.size() == 24 and not d.awake, "daylight")
	t.clock.hour = 21.
	t.set_apparitions_night(true)
	d.set_process(false)
	place(2.1, false)
	for i in 3:await physics_frame
	check(d.awake and k.figure.visible, "night")
	await capture("bridge")
	place(.90, true)
	t.soundscape.prop.stop()
	t.survival.advance(t, .05)
	check(t.survival.call_at(t) == "ghost" and not t.survival.blocked(t), "bridge interaction")
	await capture("idle")
	Input.action_press("answer_echo")
	for i in 123:t.survival.advance(t, 1./60.)
	Input.action_release("answer_echo")
	t.survival.advance(t,.34)
	d._process(.34)
	check(t.survival.fires.loans.has("keeper") and d.active == "doubt", "fourth room answer")
	check(d.speech > 0. and d.face.get_blend_shape_value(d.channels.jaw_drop) > .05, "speech")
	await capture("reply")
	t.survival.advance(t,5.)
	d._process(.4)
	check(d.speech == 0. and d.active == "neutral", "reply ended")
	await capture("rest")
	# Replay each authored exchange against the same actor, without the encounter chase.
	t.state.run.erase("umbrella_night")
	t.echo_time = -1.
	t.clock.cue_remaining = 0.
	for track in [t.chapter.dusk_dialogue, t.chapter.return_dialogue, t.chapter.familiar_dialogue]:
		check(t.exchange.start(track), "start exchange")
		for cue in track:
			var dt: float = cue.at + .34 - t.exchange.elapsed
			t.advance_time(dt)
			d._process(dt)
			check(t.player.face and (t.player.face.speech > 0.) == cue.event.begins_with("沈照　"),"player speaker "+cue.event)
			check(d.active == cue.get("keeper_pose", "neutral"), "pose " + cue.event)
			check((d.speech > 0.) == cue.has("keeper_pose"), "speaker " + cue.event)
			if track == t.chapter.dusk_dialogue and cue.at < 5.:
				await capture("welcome" if cue.at == 0. else "shen")
		check(not t.exchange.active, "exchange ended")
	check(k.visual.switch_profile(preload("res://characters/ferry_worker.tres")), "swap out")
	check(not d.awake and d.channels.is_empty(), "unbound")
	check(k.visual.switch_profile(preload("res://characters/innkeeper.tres")), "swap back")
	check(d.awake and d.channels.size() == 24 and d.active == "neutral", "rebound")
	d.set_expression("fear", 1., 0.)
	t.set_apparitions_night(false)
	check(not d.awake and d.active == "neutral" and d.speech == 0., "sunrise")
	t.queue_free()
	for i in 6:await process_frame
	print("Keeper failures ",failures)
	quit(failures)
