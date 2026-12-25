extends SceneTree
## Run with godot --headless --fixed-fps 60 --script tests/valley_route.gd

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var level := preload("res://scenes/main.tscn").instantiate()
	var night_route=OS.get_cmdline_user_args().has("night")
	if night_route:
		var clock=level.get_node("Town/TempleHillside/RuinedTemple/TownClock")
		clock.starting_hour=0.
		clock.cycle_seconds=1800.
	root.add_child(level)
	var player = level.player
	var valley = level.get_node("Valley")
	for i in 6:
		await physics_frame
	var route: Array[Vector2] = []
	for z in range(102, 24, -2):
		route.append(Vector2(valley.lane(z), z))
	var plan=preload("res://terrain/plan.gd")
	for i in [0,1]:
		for pt in plan.ROADS[i][2]:route.append(Vector2(pt[0],pt[1]))
	var start=route.size()-1
	for pt in plan.TRAIL:route.append(Vector2(pt[0],pt[2]))
	route.append(Vector2(106,-27))
	var top:Vector2=route.back()
	var descent=route.slice(start,route.size()-1)
	descent.reverse()
	route.append_array(descent)
	Input.action_press("run")
	Input.action_press("move_forward")
	for dest in route:
		for frame in 850:
			var dir := dest - Vector2(player.position.x, player.position.z)
			if dir.length() < .17:
				break
			player.orbit_yaw = atan2(-dir.x,-dir.y)
			await physics_frame
			if frame == 849:
				for j in player.get_slide_collision_count():
					var hit=player.get_slide_collision(j)
					print(hit.get_collider().get_path(),hit.get_normal(),hit.get_position())
				print(player.velocity, player.is_on_floor(),valley.last_safe)
				push_error("Blocked at %s going to %s" % [player.position, dest])
				quit(1)
				return
		if dest==top:print("Entered court ",player.position)
		if dest==top and (absf(player.position.y-32.)>.15 or not level.clock.is_night()):
			push_error("Expected night in the temple")
			quit(1)
			return
		if night_route and not level.clock.is_night():
			push_error("Lost night lighting")
			quit(1)
			return
		if not night_route and dest.y > 15 and level.clock.is_night():
			push_error("Night fell before arrival")
			quit(1)
			return
	Input.action_release("move_forward")
	Input.action_release("run")
	if absf(player.position.y-.5)>.2:
		push_error("Descent failed")
		quit(1)
		return
	var safe: Vector3 = valley.last_safe
	level.interact("ledger")
	for unsafe in [Vector3(8,-1,-20), Vector3(102,16.4,-57), Vector3(77,4.4,-57), Vector3(190,30,-10), Vector3(-75,20,10), Vector3(0,15,140), Vector3(5,20,-105)]:
		player.position = unsafe
		valley.check_bounds(player)
		if player.position != safe or not level.found.has("ledger"):
			push_error("Recovery failed at %s" % unsafe)
			quit(1)
			return
	print("PASS midnight gate, bridge, temple and descent" if night_route else "PASS valley route, dusk, terrace, deep water and four outer edges")
	level.queue_free()
	await process_frame
	OS.delay_msec(250)
	quit()
