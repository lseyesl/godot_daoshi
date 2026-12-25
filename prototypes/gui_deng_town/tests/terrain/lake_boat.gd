extends "res://tests/architecture/interiors.gd"
var boat
var folder:=""

func shot(label):
	print(label," ",boat.position," ",town.prompt.text)
	if folder.is_empty():return
	for i in 3:RenderingServer.force_draw(false)
	check(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK,"capture")

func press(key,n):
	Input.action_press(key)
	await settle(n)
	Input.action_release(key)

# Approach each waypoint through the same actions as the desktop controller.
func cruise(target:Vector2):
	for i in 580:
		var offset=target-Vector2(boat.position.x,boat.position.z)
		var error=angle_difference(boat.rotation.y,atan2(-offset.x,-offset.y))
		if offset.length()<.4 and absf(boat.speed)<.35:break
		var steer=clampf((error-boat.turn*.14)*2.,-1.,1.)
		Input.action_press("strafe_left",maxf(0.,steer))
		Input.action_press("strafe_right",maxf(0.,-steer))
		var throttle=clampf(offset.length()*.36,0.,1.) if absf(error)<.12 and offset.length()>.3 else 0.
		Input.action_press("move_forward",throttle)
		await physics_frame
	for key in ["strafe_left","strafe_right","move_forward"]:Input.action_release(key)
	await settle(23)
	var gap=target.distance_to(Vector2(boat.position.x,boat.position.z))
	print("waypoint ",target," reached ",boat.position," gap ",gap)
	check(gap<.7,"navigation "+str(target))
	return gap<.7

func run():
	var args=OS.get_cmdline_user_args()
	if args.size() and args[0].begins_with("/"):folder=args[0]
	var scene="main"
	for s in ["one_night","red_thread"]:
		if s in args:scene=s
	town=load("res://scenes/"+scene+".tscn").instantiate()
	town.capture_mouse=false
	if "fallback" in args:town.get_node("Valley").use_terrain_3d=false
	root.add_child(town)
	p=town.player
	boat=town.get_node("Valley/NorthLake/Sampan")
	await settle(12)
	check(not town.request_interaction("boat/board"),"remote boarding")
	check(boat.navigable(boat.position,0.),"berth clearance")
	check(not boat.navigable(Vector3(-13,0,-68),0.),"pier")
	check(not boat.navigable(Vector3(12,0,-99),0.),"shore")
	p.reset_at(boat.PIER)
	p.orbit_yaw=-.63
	p.orbit_pitch=-.36
	await settle(45)
	shot("pier")
	await press("interact",1)
	await settle(18)
	if p.vessel!=boat:
		push_error("boarding failed "+str(p.position)+" "+town.choose_target())
		quit(1)
		return
	check(not boat.rope.visible and boat.hull.collision_layer==0,"unmoor")
	await press("move_forward",168)
	shot("outbound")
	town.set_using_gamepad(true)
	check("左摇杆" in town.candidate().hint,"controller hints")
	town.set_using_gamepad(false)
	check(boat.position.z< -73 and not town.request_interaction("boat/land"),"water dismount")
	await press("move_forward",200)
	shot("island")
	check(boat.position.z> -85 and boat.speed==0.,"island stop")
	check(not town.request_interaction("boat/land"),"no landing on island")
	check(p.global_position.distance_to(boat.to_global(boat.HELM))<.01,"helm")
	if p.allow_views:
		p.set_first_person(true)
		await settle(10)
		shot("helm")
		p.set_first_person(false)
	await press("move_back",350)
	await settle(95)
	shot("return")
	check(boat.can_land(),"reverse to dock")
	await press("interact",1)
	await settle(12)
	check(not p.vessel and p.is_on_floor() and boat.rope.visible,"safe landing")
	check(town.request_interaction("boat/board"),"reboard")
	if "loop" in args:
		for point in [Vector2(-10.25,-75),Vector2(-15,-78),Vector2(-15,-91),Vector2(-4,-92),Vector2(6,-91),Vector2(6,-76),Vector2(-10.25,-75),Vector2(-10.25,-72.2)]:
			if not await cruise(point):break
			if point==Vector2(6,-91):shot("far-bank")
		shot("bow")
		check(town.request_interaction("boat/land"),"full circuit")
		await settle(15)
		check(not p.vessel and p.is_on_floor(),"bow landing")
		await walk_to(town.get_node("Valley"),-12.78,-65.)
		check(town.request_interaction("boat/board"),"board after circuit")
	await press("move_forward",141)
	await settle(145)
	await press("strafe_right",48)
	await settle(20)
	check(boat.rotation.y<-.6,"steer right")
	await press("move_forward",88)
	check(boat.position.x> -9,"turn and drive")
	shot("turn")
	p.reset_at(p.spawn)
	check(not p.vessel and boat.position==boat.BERTH and boat.hull.collision_layer==1,"reset")
	print("Lake boat ",scene," failures ",errors)
	town.queue_free()
	for i in 5:await process_frame
	OS.delay_msec(300)
	quit(int(errors>0))
