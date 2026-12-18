extends SceneTree
func _initialize():call_deferred("run")
func run():
	var town=preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 8:await physics_frame
	town.set_physics_process(false)
	var s=town.survival
	var room=s.room
	town.clock.hour=20.
	town.set_apparitions_night(true)
	town.player.position=Vector3(2,.04,-21)
	assert(room.source(town,s.call_at(town))=="keeper")
	room.answered(town,"keeper")
	town.player.position=Vector3(2,0,-11.5)
	room.update(town,.1)
	assert(room.source(town,"")=="pane" and room.seam.visible and not room.door.visible)
	room.answered(town,"pane")
	room.update(town,.1)
	assert(room.door.visible)
	town.player.position=Vector3(-4.52,.01,-10.)
	assert(town.request_interaction("fourth/enter"))
	assert(town.in_guest_room())
	town.clock.hour=7.
	room.update(town,.1)
	assert(town.request_interaction("fourth/leave"))
	assert(not town.in_guest_room() and not room.door.visible)
	town.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("PASS fourth room")
	quit()
