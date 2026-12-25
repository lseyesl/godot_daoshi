extends SceneTree
## Start at each entrance independently. Both crossings use the playable controller.
var town
var p
var errors:=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:
		errors+=1
		push_error(label)

func settle(n):
	for j in n:await physics_frame

func walk_to(h,x,z):
	Input.action_press("move_forward")
	for j in 390:
		var delta=h.to_global(Vector3(x,0,z))-p.global_position
		if Vector2(delta.x,delta.z).length()<.09:break
		p.orbit_yaw=atan2(-delta.x,-delta.z)
		await physics_frame
	Input.action_release("move_forward")
	await settle(10)
	return h.to_local(p.global_position)

func run():
	town=load("res://scenes/main.tscn").instantiate()
	if "fallback" in OS.get_cmdline_user_args():town.get_node("Valley").use_terrain_3d=false
	root.add_child(town)
	p=town.player
	await settle(8)
	var system=town.dwellings
	check(system.homes.size()==48,"street inventory")
	var peak=0
	var lines={}
	var kinds={}
	var bad={"opened":false,"vented":false,"dark":false,"seen":4}
	check(not system.valid({2:bad}),"invalid reading mask")
	bad.seen=1
	check(not system.valid({3:bad}),"shop rejects unrelated records")
	check(system.valid({}) and not system.valid({3:{"opened":true}}),"legacy and malformed states")
	# Check the downhill threshold and the short window aisle first.
	var first=[50,42,46,5]
	for id in first+system.homes.keys().filter(func(lot):return lot not in first):
		var h=system.homes[id]
		var label="home/%d/door"%id
		var query=PhysicsShapeQueryParameters3D.new()
		query.shape=BoxShape3D.new()
		query.shape.size=Vector3(h.width-.6,2.18,h.depth-.6)
		query.transform=h.global_transform.translated_local(Vector3(0,1.42,h.depth*.5))
		query.collision_mask=1
		for hit in h.get_world_3d().direct_space_state.intersect_shape(query,100):
			check(h.is_ancestor_of(hit.collider),"intrusion %d %s"%[id,hit.collider.get_path()])
		var start=maxf(1.2,h.approach_length+.25)
		p.reset_at(h.to_global(Vector3(h.entry,.65-h.rise,-start)))
		p.orbit_yaw=h.global_rotation.y+PI
		await settle(37)
		if start>1.3:await walk_to(h,h.entry,-1.14)
		peak=maxi(peak,system.homes.values().filter(func(v):return v.content!=null).size())
		if id==11:
			Input.action_press("move_forward")
			await settle(57)
			Input.action_release("move_forward")
			await settle(8)
			check(h.to_local(p.global_position).z<0,"closed door collision")
			p.reset_at(h.to_global(Vector3(h.entry,.37,-1.2)))
			await settle(27)
		# A cold start can offer the door before its asynchronous room is ready.
		for frame in 120:
			if h.content:break
			await physics_frame
		check(h.content!=null,"Room readiness %d"%id)
		var selected=town.choose_target()
		var opened=false
		if id==11:
			for pressed in [true,false]:
				var event=InputEventJoypadButton.new()
				event.button_index=JOY_BUTTON_X
				event.pressed=pressed
				Input.parse_input_event(event)
				await settle(3)
			opened=h.opened and town.using_gamepad
		else:opened=town.request_interaction(label)
		check(opened,"Door %d selected %s at %s"%[id,selected,h.to_local(p.global_position)])
		if not opened:continue
		await settle(20)
		var inside=await walk_to(h,h.entry,1.33)
		check(inside.z>1. and p.in_dwelling and p.surface_at_feet()==&"wood","Entry %d %s"%[id,inside])
		check(system.rain.covered,"rain cover %s"%id)
		if id==11:
			system.rain.target_rain=1.
			system.rain.advance(1.)
			check(not system.rain._rain.visible and system.rain.exposure<.1,"rain under roof")
			await walk_to(h,h.entry,.58)
			check(not town.request_interaction(label) and h.opened,"door sweep guard")
		if id!=3:
			check(h.content.bounce.visible,"indoor bounce %d"%id)
			var row=h.content.resident
			check(row==system.RECORDS.row(id),"configured trace %d"%id)
			kinds[row[0]]=true
			var key="home/%d/trace"%id
			check(not town.request_interaction(key),"distant trace %d"%id)
			await walk_to(h,h.width*.5-1.57,h.depth-.86)
			for phase in 2:
				town.clock.hour=14. if phase==0 else 22.
				check("察看" in town.candidate().hint,"new observation %d %s"%[id,town.candidate().hint])
				check(town.request_interaction(key),"trace %d %s"%[id,h.to_local(p.global_position)])
				check(town.captions.entries.get("resident",[]).has(row[2+phase]),"caption %d"%id)
				check("再看" in town.candidate().hint,"remembered %d"%id)
				check(not lines.has(row[2+phase]),"duplicate text")
				lines[row[2+phase]]=true
			if id==11:
				town.captions.show("story_test","优先显示剧情",30)
				check(town.request_interaction(key) and town.captions.label.text=="优先显示剧情","story priority")
				town.captions.clear("story_test")
				await settle(365)
				check(not town.captions.entries.has("resident"),"reading timeout")
				await walk_to(h,0.,h.depth-1.56)
				await walk_to(h,-h.width*.5+.78,h.depth-1.55)
				check(town.request_interaction("home/11/lamp") and not h.content.bounce.visible,"darkness")
			await walk_to(h,0.,h.depth*.5-.39)
			await walk_to(h,-h.width*.5+.88,h.depth*.5-.39)
			check(town.request_interaction("home/%d/window"%id),"window %d %s %s"%[id,town.choose_target(),h.to_local(p.global_position)])
			await settle(28)
			check(h.vented and h.sash.rotation.x>1.,"window rotation %d"%id)
			await walk_to(h,h.entry,1.33)
		var outside=await walk_to(h,h.entry,-1.21)
		check(outside.z<-.8 and not p.in_dwelling,"Return %d %s"%[id,outside])
		if id!=3:check(not h.content.bounce.visible,"no light leak %d"%id)
		check(not town.captions.entries.has("resident"),"caption cleanup")
		check(town.request_interaction(label),"Close %d"%id)
		print("LOT ",id," ",h.global_position,"  ",h.width," x ",h.depth,"   IN ",inside," OUT ",outside)
	var expected={}
	for lot in system.RECORDS.LOTS:expected[system.RECORDS.row(lot)[0]]=true
	check(lines.size()==2*system.RECORDS.LOTS.size() and kinds==expected,"plot and prop coverage")
	if system.RECORDS.edits.is_empty():check(kinds.size()==12,"default prop coverage")
	print("Observation texts ",lines.size()," prop sets ",kinds.size())
	print("Peak resident rooms sampled at 48 entrances ",peak)
	check(peak<system.homes.size(),"unload distant rooms")
	check(not system.homes[11].content,"room released")
	await anomaly()
	town.queue_free()
	await process_frame
	OS.delay_msec(400)
	print("PASS interiors" if errors==0 else "FAIL interiors %s"%errors)
	quit(int(errors>0))

func anomaly():
	var system=town.dwellings
	var h=system.homes[3]
	town.clock.hour=22.
	p.reset_at(h.to_global(Vector3(h.entry,.26,-1.17)))
	await settle(40)
	check(town.request_interaction("home/3/door"),"open shop")
	await settle(20)
	await walk_to(h,h.entry,1.28)
	check(town.request_interaction("home/3/door"),"close street")
	await settle(20)
	await walk_to(h,0.,2.09)
	town.clock.hour=12.
	check(not town.request_interaction("home/3/screen") and not system.hall,"day locked")
	town.clock.hour=22.
	var packed=system.resources[system.HALL]
	system.resources.erase(system.HALL)
	check(not town.request_interaction("home/3/screen") and not system.hall,"pending asset")
	system.resources[system.HALL]=packed
	var pos=p.global_position
	var view=p.camera.global_position
	check(town.request_interaction("home/3/screen"),"knock at "+str(h.to_local(pos)))
	if not system.hall:return
	check((p.camera.global_position-view).is_equal_approx(p.global_position-pos),"view shift")
	await settle(55)
	town.clock.hour=8.
	Input.action_press("run")
	var far=await walk_to(h,0.,6.4)
	Input.action_release("run")
	check(far.z>6. and system.hall!=null,"walk beyond shell "+str(far))
	await walk_to(h,0.,1.68)
	await walk_to(h,h.entry,1.26)
	check(town.request_interaction("home/3/door") and not system.hall,"return to street")
	await settle(20)
	check(h.to_local(p.global_position).z>1. and p.global_position.y<5.,"return height")
	await walk_to(h,-1.,h.depth-1.55)
	print("desk ",h.to_local(p.global_position)," ",town.choose_target())
	check(town.request_interaction("home/3/lamp"),"lamp")
	await walk_to(h,1.,1.95)
	check(town.request_interaction("home/3/paper"),"take paper "+str(h.to_local(p.global_position)))
	check(system.recorded(town),"record slip")
	var path="user://interior-test.save"
	check(town.save_game(path)==OK,"write")

	check(town.load_game(path),"read")
	await settle(8)
	for lot in system.homes:
		if lot!=3:check(town.state.run.houses.get(lot,{}).get("seen",0)==3,"restored readings %d"%lot)
	check(h.opened and system.homes[11].vented,"door and window restore")
	p.reset_at(h.to_global(Vector3(.2,.22,1.7)))
	await settle(8)
	check(not h.content.flame.visible,"lamp restore")
	check(not h.content.slip.visible,"paper restore")
	await walk_to(h,h.entry,1.26)
	check(town.request_interaction("home/3/door"),"close for memory")
	await settle(21)
	await walk_to(h,0.,2.)
	check(town.request_interaction("home/3/screen") and system.hall.memory,"memory hall")
	await walk_to(h,h.entry,1.28)
	check(town.request_interaction("home/3/door") and not system.hall,"immediate reversal")
	town.inner.return_to_gate(town)
	check(not h.opened and not town.state.run.has("houses"),"reset")
	check(not system.homes[11].vented,"closed window after reset")
	town.clock.hour=11.
	town.cycle=1
	p.reset_at(h.to_global(Vector3(0,.25,2.1)))
	await settle(30)
	check(h.content.slip.visible,"paper respawns after reset")
	check(town.request_interaction("home/3/screen") and system.hall.memory,"next cycle memory")
	town.inner.return_to_gate(town)
	check(not system.hall and h.global_position.y<1.,"reset inside memory")
