extends SceneTree
## Inspect the live town without changing saves or replacing its player camera.
var town
var folder: String
func _initialize():
	call_deferred("run")

func shot(id: String, eye: Vector3, focus: Vector3):
	town.player.camera.global_position = eye
	town.player.camera.look_at(focus)
	town.update_hillside_lighting()
	town.refresh_clock(0.)
	for i in 3:
		await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(id+".png"))!=OK:
		push_error("Cannot save "+id)
		quit(1)
	print(id," ",town.exploration.bridge.count+town.exploration.rite.steps," prints, tension ",town.tension)

func run():
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(1)
		return
	folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	town = preload("res://scenes/main.tscn").instantiate()
	town.capture_mouse = false
	root.add_child(town)
	for i in 6:
		await physics_frame
	town.set_physics_process(false)
	var p = town.player
	p.playback_enabled = false
	p.hide()
	town.controls.hide()
	town.journal.hide()
	town.clock_label.hide()
	town.prompt.hide()
	town.arrived = true
	p.position = Vector3(3.7,.14,-22.6)
	for key in town.ITEMS:
		town.interact(key)
	town.advance_echo(7.)
	town.interact("hook")
	town.clock.hour = 22.
	town.set_apparitions_night(true)
	town.interact("ring")
	var eye := Vector3(1.25,1.65,-21.65)
	var focus := Vector3(5.1,1.25,-22.8)
	if args.has("movie"):
		town.threshold.stop()
		town.soundscape.prop.stop()
		p.camera.global_position = eye
		p.camera.look_at(focus)
		town.update_hillside_lighting()
		for i in 84:
			var push := smoothstep(10.,52.,i)
			p.camera.global_position = eye.lerp(Vector3(2.82,1.61,-22.3),push)
			p.camera.look_at(focus.lerp(Vector3(5.48,.53,-22.5),push))
			town.exploration.advance(town,.1)
			town.soundscape.mixer.advance(p.position+Vector3.UP*1.4,0.,.1)
			town.update_hillside_lighting()
			await process_frame
		town.queue_free()
		for i in 5:
			await process_frame
		quit()
		return
	await shot("01-lantern",eye,focus)
	for i in 39:
		town.exploration.advance(town,.1)
		if i==7:
			await shot("02-rope",Vector3(2.02,1.75,-20.86),Vector3(3.22,1.45,-23.55))
		if i==15:
			await shot("02-steps",eye,focus)
	await shot("03-bridge",eye,focus)
	await shot("04-deck",Vector3(3.15,1.52,-22.5),Vector3(5.22,.48,-22.5))
	town.exploration.advance(town,4.)
	town.exploration.rite.turn(true)
	town.interact("ring")
	town.exploration.advance(town,1.28)
	await shot("05-keeper",Vector3(2.02,1.75,-20.86),Vector3(3.22,1.45,-23.55))
	town.exploration.advance(town,2.42)
	await shot("06-hill",Vector3(3.72,2.18,-21.22),Vector3(1.99,.65,-23.43))
	town.exploration.advance(town,2.6)
	await shot("07-token",Vector3(2.5,1.2,-21.9),Vector3(3.55,.18,-23.1))
	town.interact("token")
	var desk = town.exploration.rite.seal.global_position
	await shot("08-ledger",desk+Vector3(0,1.15,.44),desk)
	town.clock.hour = 6.6
	town.set_apparitions_night(false)
	town.exploration.advance(town,.1)
	await shot("09-morning",eye,focus)
	for memory in ["names","words"]:
		town.inner.imprint = memory
		town.inner.return_to_gate(town)
		await shot("10-"+memory,Vector3(1.7,2,-23.23),Vector3(3.78,2.02,-23.33))
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit()
