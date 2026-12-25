extends SceneTree
func _initialize():
	call_deferred("run")

func run():
	var stage := preload("stage.tscn").instantiate()
	root.add_child(stage)
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
	var d = stage.driver
	stage.set_process(false)
	d.set_process(false)
	d.auto_blink = false
	assert(d.channels.size()==24)
	check_incomplete_binding(d)
	assert(not d.set_expression("missing"))
	assert(not d.set_channels({"invalid": 1.}))
	for key in d.channels:
		var accepted: bool = d.set_channels({key: .65},0.)
		assert(accepted)
		for other in d.channels:
			var expected := .65 if key==other else 0.
			assert(absf(d.face.get_blend_shape_value(d.channels[other])-expected)<.001)
	d.reset()
	for i in 24:
		assert(d.face.get_blend_shape_value(i)==0.)
	d.set_expression("fear",1.,.4)
	d.advance(.2)
	assert(absf(d.face.get_blend_shape_value(d.channels.jaw_drop)-.34)<.001)
	d.blink()
	d.advance(.09)
	assert(d.face.get_blend_shape_value(d.channels.eyes_closed_l)>.99)
	assert(d.face.get_blend_shape_value(d.channels.upper_lid_raiser_r)<.01)
	d.reset()
	d.speech = .9
	d.advance(.1)
	assert(d.face.get_blend_shape_value(d.channels.jaw_drop)>.6)
	d.reset()
	for i in 24:
		assert(d.face.get_blend_shape_value(i)==0.)
	var args := OS.get_cmdline_user_args()
	if args.size() and DisplayServer.get_name()!="headless":
		var folder := args[0]
		DirAccess.make_dir_recursive_absolute(folder)
		await shot(folder,"stage")
		stage.hud.hide()
		stage.camera.position.x = 0.
		stage.camera.size = .267
		stage.keeper.hide()
		stage.original.show()
		stage.original.rotation.y = 0.
		await shot(folder,"original")
		stage.original.rotation.y = .72
		await shot(folder,"original_angle")
		await hair_views(stage.original, folder, "original_")
		stage.original.hide()
		stage.keeper.show()
		stage.keeper.rotation.y = .72
		await shot(folder,"angle")
		await hair_views(stage.keeper, folder, "")
		stage.keeper.rotation.y = 0.
		for key in d.channels:
			d.set_channels({key: 1.},0.)
			await shot(folder,"key_"+key)
		d.reset()
		for key in d.PRESETS:
			d.set_expression(key,1.,0.)
			await shot(folder,key)
		d.reset()
		d.blink()
		d.advance(.09)
		await shot(folder,"blink")
		d.reset()
		d.speech = .88
		d.advance(.05)
		await shot(folder,"talk")
		d.reset()
		stage.keeper.rotation.y = 1.35
		await shot(folder,"profile")
		await neck_views(stage, folder)
	print("PASS: 24 channels, transition, blink, speech, reset")
	stage.queue_free()
	await process_frame
	quit()

func shot(folder, key):
	for i in 2:await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(folder.path_join(key+".png"))
	assert(error==OK)

func hair_views(model, folder, prefix):
	var angles := {"side": PI/2, "rear_angle": 2.34, "back": PI, "opposite": -.72}
	for key in angles:
		model.rotation.y = angles[key]
		await shot(folder, prefix + key)

func neck_views(stage, folder):
	var rig: Skeleton3D = stage.keeper.find_children("*", "Skeleton3D", true, false)[0]
	var head := rig.find_bone("head")
	assert(head >= 0)
	var rest := rig.get_bone_pose_rotation(head)
	var turns := [Quaternion(Vector3.RIGHT, .31), Quaternion(Vector3.RIGHT, -.27),
			Quaternion(Vector3.UP, .50)]
	for i in turns.size():
		rig.set_bone_pose_rotation(head, turns[i] * rest)
		stage.driver.set_channels({"jaw_drop": .75 if i else 0.}, 0.)
		for angle in [0., .72, PI / 2., -PI / 2., 2.34, PI]:
			stage.keeper.rotation.y = angle
			await shot(folder, "neck_%d_%d" % [i, roundi(rad_to_deg(angle))])
	rig.set_bone_pose_rotation(head, rest)
	stage.driver.reset()

# Keep 24 named slots so a count-only check cannot hide a missing left eyelid.
func check_incomplete_binding(driver):
	var original = driver.face
	var wrong := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO,Vector3.UP,Vector3.RIGHT])
	var shapes := []
	for key in driver.channels:
		mesh.add_blend_shape("unknown" if key=="lid_tightener_l" else key)
		shapes.append(arrays)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes)
	wrong.mesh = mesh
	var accepted: bool = driver.bind(wrong)
	assert(not accepted and driver.face==original and driver.channels.has("lid_tightener_l"))
	wrong.free()
