extends SceneTree
## Headless route measures resident geometry, not visible or drawn triangles.
func _initialize():call_deferred("run")

func run():
	var start=Time.get_ticks_usec()
	var scene=preload("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	print("Ready ms ",(Time.get_ticks_usec()-start)/1000.)
	var lod=scene.tree_lod
	lod.set_process(false)
	var nodes=[]
	for entry in lod.entries:nodes.append(entry.node)
	for tree in scene.find_children("*","MeshInstance3D",true,false):
		if tree.has_meta("master_kind") and tree not in nodes:nodes.append(tree)
	print("Managed ",nodes.size())
	for eye in [Vector3(-9.6,5.55,75),Vector3(2.3,1.64,25.8),Vector3(.1,2.64,14.2),
			Vector3(-13,1.78,3),Vector3(-16,2.,-26),Vector3(8.5,2.1,-22.6),Vector3(2.3,1.64,25.8)]:
		var tick=Time.get_ticks_usec()
		lod.update_view(eye)
		while lod.task>=0:
			OS.delay_usec(100)
			lod.update_view(eye)
		var elapsed=Time.get_ticks_usec()-tick
		var count=0
		for tree in nodes:
			var mesh=tree.mesh if tree is MeshInstance3D else tree.multimesh.mesh
			for s in mesh.get_surface_count():
				count+=maxi(mesh.surface_get_array_index_len(s),mesh.surface_get_array_len(s))/3
		print("Route ",eye," tris ",count," warm ms ",elapsed/1000.," bakes ",lod.builds)
	scene.queue_free()
	await process_frame
	quit()
