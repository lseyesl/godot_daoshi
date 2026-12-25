extends SceneTree
## Optional first user argument is a screenshot directory for a rendered run.
var out := ""

func _initialize():
	call_deferred("run")

func capture(file: String):
	if out.is_empty():
		return
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(out.path_join(file+".png"))
	assert(result == OK)

func run():
	var args := OS.get_cmdline_user_args()
	if args.size():
		out = args[0]
		DirAccess.make_dir_recursive_absolute(out)
	var stage = preload("gallery.tscn").instantiate()
	root.add_child(stage)
	stage.set_process(false)
	for actor in stage.actors:
		actor.player.advance(0.)
		actor.player.pause()
	assert(stage.drivers.size()==6)
	for driver in stage.drivers:
		driver.set_process(false)
		driver.auto_blink = false
	await process_frame
	stage.layout()
	await capture("lineup")
	stage.hud.hide()
	stage.plain_mode(true)
	await capture("plain")
	for actor in stage.actors:
		actor.rotation_degrees.y = 65.
	await capture("profile")
	stage.plain_mode(false)
	for actor in stage.actors:
		actor.rotation.y = 0.
	await capture("front")
	for n in stage.actors.size():
		var actor = stage.actors[n]
		var id = stage.IDS[n]
		var d = stage.drivers[n]
		var costume: MeshInstance3D = actor.model.find_child("Costume_"+id,true,false)
		assert(costume != null and costume.visible)
		var cloth: StandardMaterial3D = costume.get_active_material(0)
		assert(cloth.albedo_texture != null and cloth.vertex_color_use_as_albedo)
		var face = d.face
		assert(d.channels.size()==24 and face.mesh.get_blend_shape_count()==24)
		stage.selected = n
		stage.layout()
		stage.camera.size = .32
		print(id, " center ", stage.look_at_y[n])
		for key in d.channels:
			var accepted = d.set_channels({key:.65},0.)
			assert(accepted)
			for other in d.channels:
				var expected := .65 if key==other else 0.
				assert(absf(face.get_blend_shape_value(d.channels[other])-expected)<.001)
		d.reset()
		for i in 24:
			assert(face.get_blend_shape_value(i)==0.)
		var rig: Skeleton3D = actor.visual.skeleton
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
			await process_frame
			assert(rig.get_bone_pose_rotation(head).angle_to(rotation*rest)<.002)
			await capture(id+"-"+pose[0])
		print(id," verified 24 channels and 7 expression and head poses")
	stage.queue_free()
	await process_frame
	quit()
