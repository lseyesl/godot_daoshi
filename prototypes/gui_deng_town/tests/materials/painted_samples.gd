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
		assert(sample.trees.entries.size() > 0)
		var prior = sample.previous_lantern
		if i==1: assert(sample.water.lantern.w>0.)
		var road = sample.palette.stone_paving
		sample.town.ambience_driver.water = .37
		sample.update_paving()
		assert(is_equal_approx(road.get_shader_parameter("wetness"),.37))
		event.keycode = KEY_W
		sample._input(event)
		assert(is_equal_approx(road.get_shader_parameter("wetness"),1.))
		var records = sample.style.originals.duplicate()
		var eye:Transform3D = sample.town.player.camera.global_transform
		event.keycode = KEY_SPACE
		sample._input(event)
		assert(not sample.trees and sample.water.lantern==prior)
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
