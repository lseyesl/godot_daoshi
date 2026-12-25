extends SceneTree
## Orthographic review with the same lighting as the keeper study.
func _initialize():
	call_deferred("run")

func run():
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var stage := preload("stage.tscn").instantiate()
	root.add_child(stage)
	stage.set_process(false)
	stage.hud.hide()
	stage.keeper.hide()
	stage.original.hide()
	stage.camera.position = Vector3(0,.39,1.)
	stage.camera.size = .24
	var d = stage.driver
	d.set_process(false)
	for id in ["ferry-worker","paper-artisan","temple-keeper"]:
		for path in ["res://assets/spirits/", "res://assets/spirits/faces/"]:
			var actor = load(path+id+".glb").instantiate()
			stage.add_child(actor)
			for part in actor.find_children("*","MeshInstance3D",true,false):
				for i in part.mesh.get_surface_count():
					var mat = part.get_active_material(i).duplicate()
					mat.metallic = 0.
					mat.vertex_color_use_as_albedo = bool(part.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR)
					part.set_surface_override_material(i,mat)
			var face = actor.find_child("SpiritFace",true,false)
			if face:
				actor.scale=Vector3.ONE / float({"ferry-worker":1.76,"paper-artisan":1.61,"temple-keeper":1.61}[id])
				actor.position.y=-.5
				var bound = d.bind(face)
				assert(bound and d.channels.size()==24)
				for pose in ["neutral","doubt","grief","anger","uncanny"]:
					d.set_expression(pose,.8,0.)
					await shot(out,id+"-"+pose)
				d.reset()
				d.blink()
				d.advance(.09)
				await shot(out,id+"-blink")
				d.reset()
				for angle in [-90,-45,45]:
					actor.rotation_degrees.y = angle
					await shot(out,id+"-turn"+str(angle))
				actor.rotation.y = PI/2
				await shot(out,id+"-side")
				actor.rotation.y = PI
				await shot(out,id+"-back")
				var rig = actor.find_children("*","Skeleton3D",true,false)[0]
				var head = rig.find_bone("head")
				var rest = rig.get_bone_pose_rotation(head)
				d.set_channels({"jaw_drop":.7},0.)
				for tilt in [.31,-.27]:
					rig.set_bone_pose_rotation(head,Quaternion(Vector3.RIGHT,tilt)*rest)
					actor.rotation.y = .72
					await shot(out,id+"-tilt"+str(tilt))
					actor.rotation.y = PI/2
					await shot(out,id+"-profile"+str(tilt))
					actor.rotation.y = PI
					await shot(out,id+"-nape"+str(tilt))
			else:
				assert(not path.ends_with("faces/"))
				await shot(out,id+"-original")
			actor.free()
	stage.queue_free()
	await process_frame
	quit()

func shot(folder: String,label: String):
	await RenderingServer.frame_post_draw
	var result = root.get_texture().get_image().save_png(folder.path_join(label+".png"))
	assert(result==OK)
