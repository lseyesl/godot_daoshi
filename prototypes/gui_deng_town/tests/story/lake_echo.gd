extends "res://tests/terrain/lake_boat.gd"

func tap(code):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.pressed=down
		root.push_input(e)

func run():
	var args=OS.get_cmdline_user_args()
	if args.size():folder=args[0]
	town=load("res://scenes/main.tscn").instantiate()
	town.capture_mouse=false
	root.add_child(town)
	p=town.player
	var a=town.survival.skills
	var lake=a.lake
	boat=lake.boat
	await settle(12)
	p.reset_at(boat.PIER)
	p.orbit_yaw=-.38
	p.orbit_pitch=-.18
	town.clock.hour=12.
	await settle(24)
	check(lake.hint(town)=="" and not lake.heard,"day")
	town.clock.hour=22.
	town.set_apparitions_night(true)
	await settle(10)
	var facts=town.facts()
	tap(KEY_B)
	await settle(100)
	print(a.notice," ",a.status(town))
	check(lake.heard and a.refusal(town,1)!="","hear only")
	shot("01-pier")
	await press("interact",1)
	await settle(18)
	check(p.vessel==boat,"board")
	await press("move_forward",102)
	tap(KEY_C)
	check(not paused,"no moving cast")
	await press("move_forward",266)
	await settle(22)
	check(not a.notice.contains("远处"),"clear stale bearing")
	check(lake.can_cast(town) and a.refusal(town,0)!="","island")
	shot("02-island")
	tap(KEY_C)
	var page=a.page
	check(paused and page.visible,"open")
	page.close()
	check(town.survival.fires.count==3,"cancel")
	tap(KEY_C)
	check(page.kind==1,"ready on opening")
	tap(KEY_LEFT)
	check(page.kind==0 and a.refusal(town,0)!="","other seal unavailable")
	tap(KEY_RIGHT)
	check(page.kind==1,"select")
	# Synthetic viewport events have no OS pointer. Avoid an unrelated 3D mouse ray when rendering is disabled.
	root.physics_object_picking=false
	var path=page.GLYPHS[1]
	for i in path.size():
		var event
		if i==0 or i==path.size()-1:
			event=InputEventMouseButton.new()
			event.button_index=MOUSE_BUTTON_LEFT
			event.pressed=i==0
		else:
			event=InputEventMouseMotion.new()
			event.button_mask=MOUSE_BUTTON_MASK_LEFT
		event.position=page.origin()+path[i]*page.zoom()
		event.global_position=event.position
		root.push_input(event,true)
	check(page.complete,"mouse stroke")
	await process_frame
	await process_frame
	shot("03-paper")
	tap(KEY_ENTER)
	check(not paused and town.state.run.has("wet_slip") and town.survival.fires.count==2,"cast")
	if paused:page.close()
	await settle(32)
	shot("04-slip")
	await press("move_back",350)
	await settle(95)
	check(boat.can_land() and not town.state.memory.has("passengers"),"return")
	await press("interact",1)
	await settle(22)
	shot("05-return")
	town.field_guide.toggle_book()
	await process_frame
	await process_frame
	shot("06-journal")
	town.field_guide.toggle_book()
	check(town.state.memory.has("passengers") and not town.state.run.has("wet_slip") and not lake.listens(town),"leave")
	check(facts==town.facts(),"quest untouched")
	var slot="user://passengers-test.bin"
	check(town.save_game(slot)==OK and town.load_game(slot) and town.state.memory.has("passengers"),"save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	town.inner.return_to_gate(town)
	check(town.state.memory.has("passengers"),"cycle")
	print("Lake echo failures ",errors)
	town.queue_free()
	for i in 5:await process_frame
	OS.delay_msec(400)
	quit(int(errors>0))
