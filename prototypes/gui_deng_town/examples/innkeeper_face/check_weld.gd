extends SceneTree
## Use production profiles. Rotate the head bone independently of the camera view.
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
	d.auto_blink = false
	for id in ["innkeeper","ferry_worker","paper_artisan","temple_keeper"]:
		var actor = load("res://characters/"+id+".tres").model_scene.instantiate()
		stage.add_child(actor)
		actor.scale=Vector3.ONE/float({"innkeeper":1.72,"ferry_worker":1.76,"paper_artisan":1.61,"temple_keeper":1.61}[id])
		actor.position.y=-.5
		for part in actor.find_children("*","MeshInstance3D",true,false):
			for i in part.mesh.get_surface_count():
				var mat = part.get_active_material(i).duplicate()
				mat.metallic = 0.
				mat.vertex_color_use_as_albedo = bool(part.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR)
				part.set_surface_override_material(i,mat)
		var face = actor.find_child("InnkeeperFace" if id=="innkeeper" else "SpiritFace",true,false)
		assert(face.mesh.get_surface_count() >= 2)
		var bound = d.bind(face)
		assert(bound and d.channels.size()==24)
		for key in d.channels:
			var accepted = d.set_channels({key:.65},0.)
			assert(accepted)
			for other in d.channels:
				var expected := .65 if key==other else 0.
				assert(absf(face.get_blend_shape_value(d.channels[other])-expected)<.001)
		d.reset()
		for i in 24:
			assert(face.get_blend_shape_value(i)==0.)
		var rig: Skeleton3D = actor.find_children("*","Skeleton3D",true,false)[0]
		var head := rig.find_bone("head")
		assert(head >= 0)
		var rest := rig.get_bone_pose_rotation(head)
		# Convert actor-space axes to the local space of the head's parent.
		var parent := rig.get_bone_global_pose(rig.get_bone_parent(head))
		var axes: Basis = (actor.global_transform.affine_inverse()*rig.global_transform*parent).basis.orthonormalized().inverse()
		for pose in [["neutral",0.,0.],["doubt",.55,0.],["anger",-.55,0.],
				["fear",0.,-.27],["grief",0.,.31],["uncanny",-.45,.18],["welcome",0.,0.]]:
			d.reset()
			var rotation := Quaternion(axes*Vector3.UP,pose[1])*Quaternion(axes*Vector3.RIGHT,pose[2])
			rig.set_bone_pose_rotation(head,rotation*rest)
			d.set_expression(pose[0],.9,0.)
			if pose[0]=="welcome":
				d.blink()
				d.speech = .9
				d.advance(.09)
				assert(face.get_blend_shape_value(d.channels.eyes_closed_l)>.99)
				assert(face.get_blend_shape_value(d.channels.jaw_drop)>.6)
			for angle in [0,45,90,180]:
				actor.rotation_degrees.y = angle
				await RenderingServer.frame_post_draw
				assert(rig.get_bone_pose_rotation(head).angle_to(rotation*rest)<.002)
				var file := "%s-%s-%d.png" % [id,pose[0],angle]
				var result = root.get_texture().get_image().save_png(out.path_join(file))
				assert(result==OK)
		print(id," verified 24 channels and 7 expression and head poses")
		actor.free()
	stage.queue_free()
	await process_frame
	quit()
