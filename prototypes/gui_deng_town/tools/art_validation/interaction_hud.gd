extends SceneTree
var town
var folder:String
func _initialize():call_deferred("run")

func shot(id:String):
	if not paused:
		var choice=town.candidate()
		town.target=choice.selected
		town.prompt.text=choice.hint
		town.field_guide._process(.2)
		town.field_guide._process(.2)
	for i in 2:await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(id+".png"))!=OK:
		push_error("Cannot capture "+id)
		quit(1)
	print(id)

func toggle(pad:=false):
	for pressed in [true,false]:
		var event
		if pad:
			event=InputEventJoypadButton.new()
			event.button_index=JOY_BUTTON_START
		else:
			event=InputEventKey.new()
			event.keycode=KEY_F1
		event.pressed=pressed
		Input.parse_input_event(event)
		await process_frame

func run():
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	town=preload("res://scenes/one_night.tscn").instantiate()
	town.capture_mouse=false
	root.add_child(town)
	for i in 6:await physics_frame
	town.set_physics_process(false)
	town.player.playback_enabled=false
	await shot("01-arrival")
	await toggle()
	await shot("02-guide")
	await toggle()
	town.player.hide()
	town.player.position=Vector3(-2.8,.14,-8.45)
	town.arrived=true
	town.refresh_journal()
	town.field_guide.intro=0.
	var camera=town.player.camera
	camera.global_position=Vector3(-1.8,1.68,-8.7)
	camera.look_at(town.item_nodes.ledger.global_position+Vector3.UP*.2)
	await shot("03-object")
	for id in town.ITEMS:town.interact(id)
	await toggle(true)
	await shot("04-gamepad")
	await toggle(true)
	town.player.position=Vector3(3.7,.14,-22.6)
	camera.global_position=Vector3(2.02,1.75,-20.86)
	camera.look_at(Vector3(3.22,1.45,-23.55))
	await shot("05-dusk")
	town.request_interaction("dusk")
	town.update_hillside_lighting()
	town.refresh_clock(15.)
	town.player.position=Vector3(-4,.14,-16)
	camera.global_position=Vector3(-4,1.6,-17)
	camera.look_at(Vector3(-4,1.5,-20))
	for i in 108:
		town.advance_time(.1)
		town.exploration.advance(town,.1)
	camera.look_at(town.innkeeper.global_position+Vector3.UP*1.5)
	for i in 23:
		town.advance_time(.1)
		town.exploration.advance(town,.1)
		if i==4:await shot("06-warning")
	await shot("07-seal")
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit()
