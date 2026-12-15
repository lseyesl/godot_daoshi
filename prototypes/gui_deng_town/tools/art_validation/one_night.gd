extends SceneTree
var town
var folder:String
func _initialize():call_deferred("run")
func shot(id:String):
	for i in 2:await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(id+".png"))!=OK:
		push_error("Cannot capture "+id)
		quit(1)
	print(id)
func run():
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	town=preload("res://scenes/one_night.tscn").instantiate()
	town.capture_mouse=false
	root.add_child(town)
	for i in 6:await physics_frame
	await shot("01-arrival")
	town.set_physics_process(false)
	town.player.playback_enabled=false
	town.arrived=true
	for id in town.ITEMS:town.interact(id)
	for id in ["invitation","ledger","letter","old_lantern"]:
		town.book.open(town,id)
		await shot("02-"+id)
		town.book.close()
	town.player.position=Vector3(3.7,.14,-22.6)
	town.player.hide()
	town.player.camera.global_position=Vector3(2.02,1.75,-20.86)
	town.player.camera.look_at(Vector3(3.22,1.45,-23.55))
	town.request_interaction("dusk")

	for i in 111:
		town.advance_time(.1)
		town.exploration.advance(town,.1)
	town.update_hillside_lighting()
	town.refresh_clock(15.)
	town.prompt.text=town.candidate().hint
	await shot("03-greeting")
	for i in 205:
		town.advance_time(.1)
		town.exploration.advance(town,.1)
	if not town.request_interaction("hook"):push_error("Cannot hang lamp")
	for hill in [false,true]:
		town.exploration.rite.turn(hill)
		for frame in 120:
			if town.exploration.rite.available(town):break
			town.advance_time(.1)
			town.exploration.advance(town,.1)
		if not town.request_interaction("ring"):push_error("Cannot ring")
		for i in 80:
			town.advance_time(.1)
			town.exploration.advance(town,.1)
			if i==36:
				town.prompt.text=town.candidate().hint
				town.player.camera.global_position=Vector3(5.5,4.1,-26.7)
				town.player.camera.look_at(Vector3(4.6,.75,-23.0))
				await shot("07-hill" if hill else "06-bridge")
	if not town.exploration.rite.released():push_error("Keeper remained")
	town.queue_free()
	await process_frame
	quit()
