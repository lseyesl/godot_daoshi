extends SceneTree
var town
var folder:String
func _initialize():call_deferred("shoot")

func shot(id:String,eye:Vector3,look:Vector3):
	town.player.camera.global_position=eye
	town.player.camera.look_at(look)
	town.refresh_clock(6.)
	town.update_hillside_lighting()
	town.target=town.choose_target()
	town.prompt.text=town.candidate().hint
	for i in 3:await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(id+".png"))!=OK:push_error(id)

func shoot():
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	town=preload("res://scenes/one_night.tscn").instantiate()
	root.add_child(town)
	town.set_physics_process(false)
	town.player.playback_enabled=false
	town.player.hide()
	town.arrived=true
	town.refresh_journal()
	for i in 4:await physics_frame
	var u=town.umbrella
	town.player.position=Vector3(1.55,.02,-6.8)
	await shot("01-inn",Vector3(3.15,1.4,-6.1),Vector3(.6,.8,-6.8))
	town.request_interaction("umbrella/take")
	town.player.position=Vector3(-6,.45,6)
	town.request_interaction("umbrella/dusk")
	town.clock.cue_remaining=0.
	u.advance(.1)
	town.clock.hour=21.
	town.player.position=Vector3(-5.,.12,3.8)
	town.player.show()
	town.player.velocity=Vector3.FORWARD*3.
	for i in 3:u.advance(.1)
	town.player.velocity=Vector3.ZERO
	for i in 10:u.advance(.1)
	await shot("05-steps",Vector3(-6.7,1.8,2.8),Vector3(-5.,.62,4.8))
	town.player.hide()
	town.player.position=Vector3(-5.65,.02,1.95)
	var eye:=Vector3(-5.8,1.6,3.32)
	var look:=Vector3(-5.67,.78,.78)
	for i in 4:u.advance(.1)
	await shot("06-listen",eye,look)
	for i in 13:u.advance(.1)
	await shot("02-door",eye,look)
	town.request_interaction("umbrella/tap")
	for i in 11:u.advance(.1)
	await shot("03-writing",eye,look)
	for i in 38:u.advance(.1)
	town.request_interaction("umbrella/leave")
	await shot("04-farewell",eye,look)
	town.queue_free()
	await process_frame
	quit()
