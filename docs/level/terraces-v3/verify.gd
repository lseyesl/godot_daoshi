extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var study=load("res://study.tscn").instantiate()
	root.add_child(study)
	study.hint.hide()
	await physics_frame
	await physics_frame
	var space=study.get_world_3d().direct_space_state
	var checks=[]
	for i in 3:
		study.jump(i)
		var eye=study.camera.position
		var counts=[]
		for j in [6,3]:
			var seen=0
			for k in 20:
				for col in range(-4,5):
					var dest=study.river[j-1].lerp(study.river[j],(k+.5)/20.)+Vector3(0,0,col*.45)
					if study.camera.is_position_in_frustum(dest) and space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,dest)).is_empty():seen+=1
			counts.append(seen)
		print(study.shots[i]," lower and upper /180: ",counts)
		checks.append(counts)
		if DisplayServer.get_name()!="headless":
			for k in 3:await RenderingServer.frame_post_draw
			var folder=OS.get_cmdline_user_args()[0]
			root.get_texture().get_image().save_png(folder.path_join(study.shots[i]+".png"))
	study.queue_free()
	await process_frame
	quit(0 if 0<checks[0][0] and checks[0][0]<90 and checks[1][1]>=90 and checks[1][0]>=160 and checks[2][1]>=140 else 1)
