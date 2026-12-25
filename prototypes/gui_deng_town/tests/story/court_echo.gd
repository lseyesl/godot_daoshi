extends SceneTree
var failures=0

func _initialize():call_deferred("run")

func check(ok,message):
	if not ok:
		failures+=1
		push_error(message)

func run():
	var scene=preload("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	for i in 6:await physics_frame
	scene.set_physics_process(false)
	var p=scene.player
	p.playback_enabled=false
	var clock=scene.clock
	var e=scene.court_echo
	var entry=Vector3(122,32.1,-27)
	p.position=entry
	clock.hour=15.
	e.advance(1.,p,clock)
	check(e.elapsed<0 and not e.spent,"Daytime trigger")
	clock.hour=18.
	clock.begin_cue()
	clock.evening_drum.play()
	e.advance(.25,p,clock)
	check(not e.spent,"Should not obscure the dusk drum")
	clock.evening_drum.stop()
	check(clock.cue_remaining>0.,"Audio cutoff changed story window")
	clock.cue_remaining=0.
	p.position=Vector3(122,23,-27)
	e.advance(.4,p,clock)
	check(not e.spent,"Triggered below court")
	p.position=entry
	for i in 3:
		e.advance([.3,.7,.8][i],p,clock)
		check(e.next==i+1 and scene.echo_caption.text==e.CAPTIONS[i],"Missing footfall")
		check((e.step.global_position-p.global_position).dot(p.camera.global_basis.z)>0,"Footfall in front")
	e.advance(1.38,p,clock)
	e.lighting(0.)
	check(e.next==4 and e.west.light_energy>1. and e.face.position!=e.rest,"No visible response")
	check(e.surfaces[0].get_shader_parameter("beat")>0 and e.drum.playing,"Drum and ripple out of sync")
	check(not clock.evening_drum.playing and not clock.morning_bell.playing,"Clock sound hijacked")
	e.advance(5.,p,clock)
	e.advance(.5,p,clock)
	check(e.elapsed<0 and e.spent and scene.echo_caption.text.is_empty(),"Repeated without dawn")
	for leave in [true,false]:
		clock.hour=7.
		e.advance(.1,p,clock)
		clock.hour=22.
		p.position=entry
		e.advance(3.1,p,clock)
		check(e.spent and e.next==4,"Next night not armed")
		if leave:p.position=Vector3(104,32,-27)
		else:clock.hour=6.
		e.advance(.02,p,clock)
		check(e.elapsed<0 and e.face.position==e.rest and not e.drum.playing and not e.step.playing,"Residual event")
		check(e.surfaces[1].get_shader_parameter("beat")==-1. and scene.echo_caption.text.is_empty(),"Residual effects")
		check(e.spent==leave,"Wrong rearm state")
	if not failures:print("PASS court sound, direction, caption, drum, water, interruption and next night")
	scene.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit(1 if failures else 0)
