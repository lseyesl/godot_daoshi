extends "res://tools/art_validation/architecture/interiors.gd"
func run():
	folder=OS.get_cmdline_user_args()[0]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	town=load("res://scenes/main.tscn").instantiate()
	town.capture_mouse=false
	root.add_child(town)
	p=town.player
	p.playback_enabled=false
	p.model.hide()
	town.sky.frozen=true
	town.sky.reset_phase()
	for layer in town.find_children("*","CanvasLayer",true,false):layer.visible=false
	var homes=town.dwellings.homes
	p.global_position=homes[11].to_global(Vector3(0,.18,1.1))
	for i in 20:await physics_frame
	town.set_physics_process(false)
	for lot in [2,4,5,6,7,8,9,10,11,12,15,31]:
		var h=homes[lot]
		var eye=Vector3(-.45,1.6,h.depth-2.67)
		var focus=Vector3(h.width*.5-.74,1.27,h.depth-.74)
		await shoot(h,"%02d-day"%lot,eye,focus,14.)
		await shoot(h,"%02d-night"%lot,eye,focus,23.)
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit()
