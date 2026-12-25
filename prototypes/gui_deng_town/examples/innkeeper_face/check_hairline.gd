extends SceneTree
## godot --audio-driver Dummy --resolution 800x500 --script examples/innkeeper_face/check_hairline.gd [-- OUTPUT]
## The orthographic camera and the forehead region below are paired for these two profiles.
const SIZE := Vector2i(800,500)
# Central forehead only. The hairpin, bun and gaps past the temples are outside.
const FOREHEAD := Rect2i(310,150,200,61)

func _initialize():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless":
		push_error("Hairline check needs a graphical renderer")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() else ""
	if out!="" and DirAccess.make_dir_recursive_absolute(out)!=OK:
		push_error("Cannot create "+out)
		quit(2)
		return
	var stage := preload("stage.tscn").instantiate()
	root.add_child(stage)
	stage.set_process(false)
	stage.hud.hide()
	stage.keeper.hide()
	stage.original.hide()
	stage.camera.position = Vector3(0,.42,1.)
	stage.camera.size = .20
	stage.get_world_3d().environment.background_color = Color.MAGENTA
	var failures := 0
	for id in ["ferry_worker","paper_artisan"]:
		var actor: Node3D = load("res://characters/"+id+".tres").model_scene.instantiate()
		stage.add_child(actor)
		# Centre the same 200 x 61 test window on the GNM forehead, below the bun.
		stage.camera.size = .16
		stage.camera.position.y = .41 if id=="ferry_worker" else .435
		actor.scale=Vector3.ONE/float({"innkeeper":1.72,"ferry_worker":1.76,"paper_artisan":1.61,"temple_keeper":1.61}[id])
		actor.position.y=-.5
		for part in actor.find_children("*","MeshInstance3D",true,false):
			for i in part.mesh.get_surface_count():
				var mat = part.get_active_material(i).duplicate()
				mat.metallic = 0.
				mat.vertex_color_use_as_albedo = bool(part.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR)
				part.set_surface_override_material(i,mat)
		var rig: Skeleton3D = actor.find_children("*","Skeleton3D",true,false)[0]
		var head := rig.find_bone("head")
		var rest := rig.get_bone_pose_rotation(head)
		var parent := rig.get_bone_global_pose(rig.get_bone_parent(head))
		var axes := (actor.global_transform.affine_inverse()*rig.global_transform*parent).basis.orthonormalized().inverse()
		for pitch in [0,-16]:
			var pose := Quaternion(axes*Vector3.RIGHT,deg_to_rad(pitch))*rest
			rig.set_bone_pose_rotation(head,pose)
			for yaw in [0,-45,45]:
				actor.rotation_degrees.y = yaw
				await RenderingServer.frame_post_draw
				var file := "%s_%d_%d.png" % [id,pitch,yaw]
				var img := root.get_texture().get_image()
				if img.get_size()!=SIZE or not background(img.get_pixel(0,0)):
					push_error("Expected 800x500 with magenta background")
					quit(2)
					return
				if rig.get_bone_pose_rotation(head).angle_to(pose)>.002:
					push_error("Head rotation was overridden")
					quit(2)
					return
				if out!="" and img.save_png(out.path_join(file))!=OK:
					push_error("Cannot write "+file)
					quit(2)
					return
				var pixels := 0
				for y in range(FOREHEAD.position.y,FOREHEAD.end.y):
					for x in range(FOREHEAD.position.x,FOREHEAD.end.x):
						if background(img.get_pixel(x,y)):
							pixels += 1
				print(file," forehead background pixels ",pixels)
				if pixels>0:
					failures += 1
		actor.free()
	stage.queue_free()
	await process_frame
	print("Hairline failures ",failures," / 12")
	quit(1 if failures else 0)

func background(color: Color) -> bool:
	return color.r>.78 and color.b>.78 and color.g<.31
