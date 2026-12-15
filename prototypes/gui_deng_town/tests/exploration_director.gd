extends SceneTree
var failures := 0
func _initialize():
	call_deferred("run")

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)

func run():
	var town = preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 6:
		await physics_frame
	town.set_physics_process(false)
	var p = town.player
	p.playback_enabled = false
	var director = town.exploration
	var bridge = director.bridge
	var clock = town.clock
	check(bridge.marks.size()==7,"missing footprint anchors")
	for mark in bridge.marks:
		check(not mark.visible and mark.global_basis.y.y>.9,"print orientation")
	p.position = Vector3(3.7,.14,-22.6)
	town.arrived = true
	clock.hour = 22.
	town.set_apparitions_night(true)
	director.advance(town,1.)
	check(not bridge.spent,"early crossing")
	for item in town.ITEMS:
		town.interact(item)
	town.interact("hook")
	director.advance(town,1.)
	check(director.focus=="ledger" and bridge.elapsed<0.,"ledger overwritten")
	director.advance(town,5.7)
	director.advance(town,1.5)
	check(bridge.elapsed<0. and town.echo_caption.text.is_empty() and town.echoes==2,"missing quiet interval after ledger")
	clock.hour = 12.
	town.set_apparitions_night(false)
	director.advance(town,1.)
	check(bridge.elapsed<0. and not town.innkeeper.figure.visible,"daytime trigger")
	clock.hour = 17.999
	clock.advance(.2)
	director.advance(town,.3)
	check(bridge.elapsed<0.,"dusk drum overlap")
	clock.evening_drum.stop()
	check(not town.exploration.rite.available(town),"Stopped audio bypassed the narrative window")
	director.advance(town,clock.lock_duration)
	p.position.y = 15.
	director.advance(town,.5)
	check(bridge.elapsed<0.,"wrong elevation")
	p.position.y = .14
	town.interact("ring")
	director.advance(town,.25)
	p.position.x = -12.
	director.advance(town,.1)
	check(not bridge.spent and town.echo_caption.text.is_empty(),"premature consumption")
	p.position.x = 3.7
	town.interact("ring")
	for i in 39:
		director.advance(town,.1)
	var shade = town.hanging_lantern.get_node("Visual").get_active_material(0)
	check(shade.emission_energy_multiplier<.1,"paper did not dim")
	check(bridge.count==7 and bridge.spent and bridge.splash.playing,"lost steps")
	check(town.hook_light.light_energy<.2 and town.tension>.85 and not town.soundscape.mixer.events_enabled,"lighting and sound focus")
	for mark in bridge.marks:
		check(mark.visible,"missing wet print")
	clock.hour = 5.999
	clock.advance(.2)
	check(is_equal_approx(shade.emission_energy_multiplier,bridge.emission),"paper did not recover")
	check(not bridge.step.playing and not bridge.splash.playing and town.echo_caption.text.is_empty(),"morning cleanup")
	check(is_equal_approx(town.hook_light.light_energy,2.15) and town.ritual_done,"lamp restoration")
	clock.morning_bell.stop()
	clock.hour = 22.
	town.set_apparitions_night(true)
	director.advance(town,1.)
	check(bridge.elapsed<0.,"bridge repeated next night")
	check(director.priority(town,"FerryWorker")>director.priority(town,"RiverLight"),"ferry priority after hanging lamp")
	check(director.priority(town,"PaperArtisan")>director.priority(town,"PaperEffigy"),"letter gate")
	# Place a pair in an unobstructed test volume to exercise line of sight and priority.
	var artisan = town.apparitions.get_node("PaperArtisan")
	var effigy = town.apparitions.get_node("PaperEffigy")
	p.position = Vector3(0,80,0)
	artisan.position = Vector3(1,80,-3)
	effigy.position = Vector3(-1,80,-3)
	p.camera.global_position = Vector3(0,81,0)
	p.camera.look_at(Vector3(0,81,4))
	director.advance(town,4.)
	check(not director.active_ghost,"behind-camera reveal")
	p.camera.look_at(Vector3(0,81,-4))
	director.advance(town,.3)
	check(director.active_ghost==artisan and not effigy.started,"letter should prioritize artisan")
	director.advance(town,7.)
	director.advance(town,2.)
	check(artisan.seen and not effigy.started,"sighting cooldown")
	director.advance(town,2.1)
	check(effigy.started,"next eligible ghost")
	for memory in ["names","words"]:
		town.inner.imprint = memory
		town.inner.return_to_gate(town)
		check(not director.active_ghost and not bridge.spent and town.tension==0.,"stale state")
		check(bridge.memory_tags.get_child_count()==(4 if memory=="names" else 1),"wrong memory")
		check(not effigy.figure.visible and not effigy.accent.visible,"ghost after reset")
	# Returning with the confession starts a fresh crossing and recovers fully without a phase change.
	p.position = Vector3(3.7,.14,-22.6)
	clock.hour = 22.
	town.set_apparitions_night(true)
	for key in town.ITEMS:
		town.interact(key)
	town.advance_echo(7.)
	town.interact("hook")
	town.interact("ring")
	director.advance(town,1.)
	check(bridge.count==1 and town.echo_caption.text=="桥灯是我挂的。","confession replay")
	for i in 90:
		director.advance(town,.1)
	check(bridge.elapsed<0. and town.echo_caption.text.is_empty() and not bridge.marks[0].visible,"normal recovery")
	check(is_equal_approx(town.hook_light.light_energy,2.15) and town.tension<.1,"tension release")
	if not failures:
		print("PASS ledger priority, day and elevation, drum, abort, seven prints, dawn, ghost selection, cooldown and both memories")
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit(int(failures>0))
