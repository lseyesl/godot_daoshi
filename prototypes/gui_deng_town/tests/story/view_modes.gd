extends SceneTree
func _initialize():call_deferred("run")
func run():
	for mode in ["town","director","chapter"]:
		var town=load("res://scenes/one_night.tscn" if mode=="chapter" else "res://scenes/main.tscn").instantiate()
		if mode=="director":town.set_meta("director_session",true)
		town.capture_mouse=false
		root.add_child(town)
		for i in 8:await physics_frame
		var p=town.player
		assert(not p.first_person and p.model.visible)
		var key=InputEventKey.new()
		key.keycode=KEY_V
		key.pressed=true
		p._unhandled_input(key)
		if mode=="town":
			assert(p.first_person and not p.model.visible)
			assert(p.camera.global_position.distance_to(p.global_position+Vector3.UP*1.55)<.25)
			p.rotate_camera(Vector2(1.,1.3))
			p.update_camera()
			assert(p.orbit_pitch< -1.)
			p._unhandled_input(key)
			assert(p.orbit_pitch>=-.83 and p.camera.current and p.model.visible)
		assert(not p.first_person)
		town.queue_free()
		await process_frame
	OS.delay_msec(300)
	print("PASS switch, eye, chapter and director isolation")
	quit()
