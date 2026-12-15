extends SceneTree
var town
var folder:String
func _initialize():call_deferred("run")

func shot(id:String,eye:Vector3,focus:Vector3):
	town.player.camera.global_position=eye
	town.player.camera.look_at(focus)
	for i in 3:await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(id+".png"))!=OK:
		push_error("Cannot capture "+id)
		quit(1)
	print(id)

func run():
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	town=preload("res://scenes/one_night.tscn").instantiate()
	root.add_child(town)
	for i in 5:await physics_frame
	town.set_physics_process(false)
	town.player.playback_enabled=false
	town.player.hide()
	town.journal.get_parent().hide()
	town.arrived=true
	town.player.position=Vector3(-2,.14,-9)
	town.interact("letter")
	town.interact("ledger")
	town.advance_time(.1)
	var cup=town.tea.global_position
	await shot("01-tea",cup+Vector3(.53,.44,.92),cup+Vector3.UP*.17)
	town.interact("old_lantern")
	town.player.position=Vector3(-8.24,.14,-10.98)
	for hill in [false,true]:
		town.yard.turn(town,hill)
		await shot("05-hill" if hill else "05-river",Vector3(-8.24,1.78,-9.1),Vector3(-8.24,1.34,-11.45))
	town.player.position=Vector3(3.7,.14,-22.6)
	town.request_interaction("dusk")
	town.update_hillside_lighting()
	for i in 59:
		town.advance_time(.1)
		town.exploration.advance(town,.1)
	await shot("02-door",Vector3(4.4,1.55,-9.45),Vector3(.85,1.16,-8.5))
	town.player.position=Vector3(-4,.14,-16)
	town.player.camera.global_position=Vector3(-4,1.6,-17)
	town.player.camera.look_at(Vector3(-4,1.5,-20))
	for i in 49:
		town.advance_time(.1)
		town.exploration.advance(town,.1)
	town.player.camera.look_at(town.innkeeper.global_position+Vector3.UP*1.5)
	for i in 26:
		town.advance_time(.1)
		town.exploration.advance(town,.1)
	for i in 3:await physics_frame
	town.advance_time(.05)
	var face=town.innkeeper.global_position+Vector3.UP*1.32
	await shot("03-reach",town.player.global_position+Vector3.UP*1.46+(town.player.global_position-town.innkeeper.global_position).normalized()*.95,face)
	if not town.request_interaction("seal"):push_error("Missing seal")
	await shot("04-seal",town.player.global_position+Vector3.UP*1.46+(town.player.global_position-town.innkeeper.global_position).normalized()*.95,face)
	town.queue_free()
	await process_frame
	quit()
