extends SceneTree
## Capture a night visit, the player's imprint and the return without a save file.
var town
var p
var folder:String
func _initialize():call_deferred("run")

func shot(id,eye,focus):
	p.camera.global_position=eye
	p.camera.look_at(focus)
	town.update_hillside_lighting()
	town.refresh_clock(0.)
	for i in 3:await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(id+".png"))!=OK:
		push_error("Capture failed")
		quit(1)
	print(id)

func act(key):
	if town.choose_target()!=key:
		push_error("Cannot perform "+key)
		quit(1)
		return
	town.interact(key)

func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or DisplayServer.get_name()=="headless":
		quit(1)
		return
	folder=args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	town=preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 6:await physics_frame
	town.set_physics_process(false)
	p=town.player
	p.playback_enabled=false
	p.hide()
	town.controls.hide()
	town.arrived=true
	town.clock.hour=23.
	town.set_apparitions_night(true)
	for key in town.ITEMS:town.interact(key)
	town.advance_echo(7.)
	town.interact("hook")
	var previous = p.position
	town.advance_echo(7.)
	p.position = Vector3(3.7,.14,-22.6)
	town.exploration.rite.turn(true)
	town.interact("ring")
	town.exploration.advance(town,6.2)
	town.interact("token")
	p.position = previous
	var event=town.inner
	p.position=Vector3(120.45,32.1,-29.46)
	act("drum")
	await create_timer(1.4).timeout
	await shot("01-drum",Vector3(120.2,33.7,-27.7),event.WEST)
	event.advance(town,1.4)
	p.position=Vector3(119.8,32.1,-24.52)
	event.advance(town,3.4)
	await shot("02-paper",Vector3(120.45,33.6,-26.3),event.EAST+Vector3.UP*.36)
	act("names")
	await shot("03-imprint",Vector3(120.45,33.4,-25.4),event.EAST+Vector3.UP*.28)
	act("rope")
	event.advance(town,.52)
	await shot("04-bell",Vector3(120.45,33.4,-25.4),event.EAST+Vector3.UP*.28)
	event.advance(town,2.3)
	p.show()
	for i in 110:p.update_camera()
	await shot("05-return",p.camera.global_position,p.camera.global_position-p.camera.global_basis.z*4.)
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit()
