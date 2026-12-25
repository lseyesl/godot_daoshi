extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var study = preload("res://examples/materials/gate_study.tscn").instantiate()
	root.add_child(study)
	while study.busy: await process_frame
	var cam = study.town.player.camera
	var view = cam.global_transform
	var env = cam.environment
	var post = study.structure.nodes.post
	var mesh = post.mesh
	assert(study.structure.count>0 and study.garden.count>0)
	for i in [0,1,2,3,0,3,1]:
		var input = InputEventKey.new()
		input.keycode=KEY_1+i
		input.pressed=true
		study._input(input)
		assert(cam.global_transform==view and cam.environment==env)
		assert(post.visible==(i>0) and post.mesh==mesh)
		assert(post.material_override==(study.stock.post if i<2 else study.coatings.post))
		assert(study.garden.nodes.leaf.visible==(i==3))
		assert(study.town.clock.hour==15.)
	print("PASS four variants, geometry reuse, light environment, camera and return")
	study.queue_free()
	await process_frame
	quit()
