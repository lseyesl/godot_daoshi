extends SceneTree
var town
var p
var folder
func _initialize():call_deferred("run")

func shoot(h,id,eye,focus,hour):
	town.clock.hour=hour
	town.set_apparitions_night(town.clock.is_night())
	town.update_hillside_lighting()
	p.global_position=h.to_global(Vector3(eye.x,eye.y-1.46,eye.z))
	town.dwellings.advance(town)
	p.camera.global_position=h.to_global(eye)
	p.camera.look_at(h.to_global(focus))
	p.camera.fov=72.
	p.camera.force_update_transform()
	p.camera.reset_physics_interpolation()
	for i in 2:await physics_frame
	for i in 2:RenderingServer.force_draw(false)
	if root.get_texture().get_image().save_png(folder+"/"+id+".png")!=OK:
		quit(1)
	print(id)

func run():
	folder=OS.get_cmdline_user_args()[0]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	town=load("res://scenes/main.tscn").instantiate()
	town.capture_mouse=false
	root.add_child(town)
	for i in 6:await physics_frame
	p=town.player
	p.playback_enabled=false
	p.model.hide()
	town.sky.frozen=true
	town.sky.reset_phase()
	for layer in town.find_children("*","CanvasLayer",true,false):layer.visible=false
	var system=town.dwellings
	system.resources[system.ROOM]=load(system.ROOM)
	# Local poses are identical across revisions. Hide HUD and the player, keep town lighting.
	var filter=OS.get_cmdline_user_args().slice(1)
	var shots=[
		[25,"stock",Vector3(.04,4.96,2.31),Vector3(-1.18,4.59,1.)],
		[25,"packets",Vector3(-.46,4.6,2.72),Vector3(-1.7,3.96,1.97)],
		[21,"bed",Vector3(.24,4.62,2.42),Vector3(-1.38,3.87,3.18)],
		[19,"chairs",Vector3(.98,1.47,2.62),Vector3(-.47,.86,3.86)],
		[21,"planks",Vector3(.46,4.42,2.89),Vector3(-.59,3.34,.79)],
		[19,"hearth19",Vector3(-.74,1.61,2.61),Vector3(-2.42,1.45,.73)],
		[19,"wall19",Vector3(.28,1.63,3.14),Vector3(.51,1.64,4.91)],
		[25,"scroll",Vector3(-.45,4.78,2.16),Vector3(-2.13,4.73,1.45)],
		[25,"screen",Vector3(-.49,4.64,2.57),Vector3(.61,4.12,.62)],
		[21,"entry21",Vector3(-.15,1.56,2.64),Vector3(.16,1.41,0)],
		[19,"entry19",Vector3(.41,1.64,2.87),Vector3(.02,1.41,0)],
		[25,"entry25",Vector3(-.15,1.56,2.64),Vector3(.16,1.41,0)],
		[21,"shoes",Vector3(.49,4.39,3.93),Vector3(-.799,3.4,2.88)],
		[21,"basin",Vector3(.017,4.46,1.48),Vector3(-1.53,3.74,1.18)],
		[21,"wash",Vector3(.35,4.43,3.34),Vector3(-1.03,3.61,1.65)],
		[19,"seat",Vector3(-1.51,1.62,2.58),Vector3(.12,.96,4.02)],
		[25,"desk",Vector3(.59,4.56,4.07),Vector3(-1.25,3.84,2.34)],
		[21,"mend",Vector3(-.46,4.36,3.13),Vector3(-system.homes[21].width*.5+.78,3.69,3.31)],
		[19,"supper",Vector3(.38,1.54,2.48),Vector3(0,.91,system.homes[19].depth-.97)],
		[25,"ledger",Vector3(-.21,4.47,3.46),Vector3(-system.homes[25].width*.5+1.14,3.85,1.62)],
		[25,"book",Vector3(-.94,4.71,3.65),Vector3(-system.homes[25].width*.5+.73,3.95,2.88)],
		[19,"bowl",Vector3(.62,1.84,system.homes[19].depth-1.51),Vector3(0,.94,system.homes[19].depth-.97)],
		[17,"lamp",Vector3(-.35,1.58,2.86),Vector3(-1.32,1.39,.89)],
		[37,"paper",Vector3(-1.14,1.56,2.55),Vector3(-1.32,1.39,.89)],
		[41,"dye",Vector3(-.4,1.58,2.87),Vector3(-1.34,1.32,.85)],
		[19,"kitchen",Vector3(.86,1.62,3.96),Vector3(-2.17,1.25,.88)],
		[11,"hearth",Vector3(1.45,1.6,3.27),Vector3(-1.,1.24,.68)],
		[21,"sleep",Vector3(.44,4.65,4.03),Vector3(-1.11,4.19,1.48)],
		[25,"store",Vector3(.73,4.7,4.07),Vector3(-1.2,4.26,1.74)],
		[9,"landing",Vector3(1.44,4.63,5.53),Vector3(-.69,4.4,3.68)],
		[10,"nursery",Vector3(1.47,1.65,3.48),Vector3(-1.,1.19,.85)],
		[7,"hall",Vector3(.35,1.64,.68),Vector3(.04,1.37,4.55)],
		[22,"loom",Vector3(.16,1.57,2.76),Vector3(-1.71,1.4,.86)],
		[9,"apothecary",Vector3(.03,1.61,3.87),Vector3(-1.31,1.31,.96)],
		[35,"fisher",Vector3(.47,1.67,3.76),Vector3(-1.85,1.27,.79)],
		[19,"dining",Vector3(-.43,1.65,.46),Vector3(.48,1.18,3.62)]]
	if "district" in filter:
		shots=[]
		filter.erase("district")
		for lot in system.RECORDS.LOTS:
			if lot in [19,21,25]:continue
			var home=system.homes[lot]
			var side=-1. if home.entry<-.1 else 1.
			shots.append([lot,"home%02d"%lot,Vector3(.24*side,1.56,minf(3.15,home.depth-.54)),Vector3((-home.width*.5+1.31)*side,1.29,.77)])
	for shot in shots:
		if not filter.is_empty() and not shot[1] in filter:continue
		var h=system.homes[shot[0]]
		p.global_position=h.to_global(shot[2]-Vector3.UP*1.4)
		for i in 12:await physics_frame
		town.set_physics_process(false)
		system.advance(town)
		if not h.content:
			push_error("Unloaded room %s"%shot[0])
			quit(1)
			return
		await shoot(h,shot[1],shot[2],shot[3],14.)
	town.queue_free()
	await process_frame
	OS.delay_msec(400)
	quit()
