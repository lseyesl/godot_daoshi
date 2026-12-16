extends SceneTree
func _initialize():
	call_deferred("run")

func run():
	var sample = preload("res://examples/materials/painted.tscn").instantiate()
	root.add_child(sample)
	var event := InputEventKey.new()
	event.pressed = true
	for step in 4:
		var i = step % 3
		for frame in 60:
			if not sample.busy: break
			await physics_frame
		assert(not sample.busy and sample.index == i and sample.active)
		assert(sample.style.originals.size() > 0)
		var records = sample.style.originals.duplicate()
		var eye:Transform3D = sample.town.player.camera.global_transform
		event.keycode = KEY_SPACE
		sample._input(event)
		assert(not sample.active and sample.accents.is_empty())
		assert(sample.town.player.camera.environment == sample.original_env)
		for r in records:
			assert((r[0].material_override if r[1]<0 else r[0].get_surface_override_material(r[1])) == r[2])
		sample._input(event)
		assert(sample.active and sample.town.player.camera.global_transform == eye)
		print("sample ",i," overrides ",records.size())
		if step == 3: break
		event.keycode = [KEY_2,KEY_3,KEY_1][i]
		sample._input(event)
	sample.queue_free()
	await process_frame
	print("painted samples OK")
	quit()
