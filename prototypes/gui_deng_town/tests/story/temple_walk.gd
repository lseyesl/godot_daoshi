extends SceneTree
## Actual player motion through the inner gateway, drum, bell and back.
func _initialize():call_deferred("run")
func run():
	var town=preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	var p=town.player
	for i in 6:await physics_frame
	p.reset_at(Vector3(106,32.2,-27))
	town.arrived=true
	town.clock.hour=22.
	town.set_apparitions_night(true)
	for item in town.ITEMS:town.interact(item)
	town.interact("hook")
	var previous = p.position
	town.advance_echo(7.)
	p.position = Vector3(3.7,.14,-22.6)
	town.exploration.rite.turn(true)
	town.interact("ring")
	town.exploration.advance(town,6.2)
	town.interact("token")
	p.position = previous
	var ok=true
	for dest in [Vector2(120.45,-27),Vector2(120.45,-29.46),Vector2(119.8,-24.52),Vector2(121.1,-24.52),Vector2(120.45,-27),Vector2(106,-27)]:
		Input.action_press("move_forward")
		for i in 1100:
			var dir=dest-Vector2(p.position.x,p.position.z)
			if dir.length()<.13:break
			p.orbit_yaw=atan2(-dir.x,-dir.y)
			await physics_frame
		Input.action_release("move_forward")
		for i in 14:await physics_frame
		if Vector2(p.position.x,p.position.z).distance_to(dest)>.4:
			for i in p.get_slide_collision_count():print(p.get_slide_collision(i).get_collider().get_path(),p.get_slide_collision(i).get_position())
			push_error("Blocked at %s toward %s"%[p.position,dest])
			ok=false
			break
		if dest.y< -29.:
			for i in 500:await physics_frame
			if town.choose_target()!="drum":
				push_error("Unreachable drum")
				ok=false
			town.interact("drum")
			for i in 260:await physics_frame
		if dest.y> -25.:
			if town.choose_target()!=("names" if dest.x<120.45 else "words"):
				push_error("Missed paper at %s"%p.position)
				ok=false
		print("Reached ",p.position," ",town.choose_target())
	if ok:print("PASS temple court return walk")
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit(0 if ok else 1)
