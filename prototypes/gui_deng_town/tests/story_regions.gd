extends SceneTree
var failures:=0
func check(ok:bool,description:String):
	if not ok:
		push_error(description)
		failures+=1
func _initialize():call_deferred("run")
func run():
	var town=preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 6:await physics_frame
	town.set_physics_process(false)
	town.player.playback_enabled=false
	var region=town.regions.inn
	var old=region.anchor.global_position+Vector3.UP*1.4
	var delta=Vector3(20,0,0)
	var lamp=town.desk_light.global_position
	var tint=town.director.zones[1][0]
	region.anchor.global_position+=delta
	region.refresh()
	var audio=town.soundscape.mixer.zones[0]
	check(not town.player.room.contains(old) and town.player.room.contains(old+delta),"camera")
	check(audio.weight(old)==0. and audio.weight(old+delta)>.9,"audio")
	check(town.desk_light.global_position.is_equal_approx(lamp+delta) and town.director.zones[1][0].is_equal_approx(tint+delta),"light grade")
	region.anchor.rotation.y=PI/2.
	region.refresh()
	check(audio.global_position.is_equal_approx(region.anchor.to_global(region.bounds.get_center())),"rotated room")
	var cp=town.get_node("Valley").checkpoints
	cp.history.clear()
	cp.remember(Vector3.ZERO,"early")
	cp.remember(Vector3.RIGHT*4,"early")
	cp.remember(Vector3.LEFT*5,"late")
	cp.exclusions.append(AABB(Vector3(3,-1,-1),Vector3.ONE*2))
	var probe=func(p):return p.x>=0
	check(cp.recover("early",Vector3.UP,probe)==Vector3.ZERO,"blocked latest")
	check(cp.recover("late",Vector3.UP,probe)==Vector3.UP,"phase fallback")
	check(cp.recover("late",Vector3.LEFT,probe)==Vector3.INF,"unsafe fallback")
	var p=town.player
	check(not cp.clear_at(p,p.capsule,p.body.position,Vector3.UP*90.),"missing ground")
	town.free()
	await process_frame
	OS.delay_msec(350)
	print("Region and checkpoint failures ",failures)
	quit(int(failures>0))
