extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var demo=preload("res://examples/architecture/mid_court.tscn").instantiate()
	root.add_child(demo)
	while demo.busy: await process_frame
	var camera=demo.camera.transform
	var light=demo.sun.transform
	for n in 2:
		await demo.choose(0)
		await demo.choose(1)
		var batches=[]
		for obj in demo.items:
			if obj is MeshInstance3D: continue
			for child in obj._output.get_children():
				if child is MultiMeshInstance3D or (child is MeshInstance3D and child.mesh):
					assert(not child.material_override)
					batches.append(child)
		await demo.choose(2)
		var changed=0
		for child in batches:
			assert(is_instance_valid(child))
			if child.material_override: changed+=1
		assert(changed>10)
		assert(demo.camera.transform==camera and demo.sun.transform==light)
		await demo.choose(1)
		for child in batches: assert(not child.material_override)
		print("PASS same camera, light, geometry and restore, overrides ",changed)
	demo.queue_free()
	await process_frame
	quit()
