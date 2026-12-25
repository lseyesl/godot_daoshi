extends SceneTree
const Visual = preload("res://addons/character_system/visual.gd")
const Player = preload("res://scripts/player.gd")
const NAMES := ["shen_zhao","innkeeper","ferry_worker","paper_artisan","temple_keeper"]
var count := 0
var failures := 0
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	count += 1
	if not ok:
		failures += 1
		push_error(label)

func check_costume(actor, id: String) -> void:
	var hero := id == "shen_zhao"
	check((actor.robe != null) == hero, id+" robe binding")
	var painted := false
	for part in actor.model.skin.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var format: int = part.mesh.surface_get_format(i)
			painted = painted or bool(format & Mesh.ARRAY_FORMAT_COLOR)
			if not hero:
				continue
			var material = part.mesh.surface_get_material(i)
			check(not material.resource_name.contains("stitch") and not material.resource_name.begins_with("Repaired ochre"), "shoulder repair")
			if material.resource_name.begins_with("Blue-grey robe"):
				check(part.get_active_material(i) == actor.robe and bool(format & Mesh.ARRAY_FORMAT_TEX_UV2), "robe surface")
				check(actor.robe.get_shader_parameter("cloth") == material.albedo_texture, "robe atlas")
	check(painted, id+" vertex dye")

func run():
	var actor := Player.new()
	actor.playback_enabled = false
	root.add_child(actor)
	var v := actor.model
	actor.position = Vector3(2,0,3)
	actor.velocity = Vector3(1,0,-1)
	var item := Marker3D.new()
	check(v.attach_item("left_hand",item),"attach")
	var camera := actor.camera
	var old_profile = actor.character_profile
	var old_skin = v.skin
	var bad = old_profile.duplicate(true)
	bad.required_actions = PackedStringArray(["missing"])
	check(not actor.switch_profile(bad) and v.skin==old_skin and item.is_inside_tree(),"atomic failure")
	bad = old_profile.duplicate(true)
	bad.capsule_radius = 2.
	check(not v.validate(bad).errors.is_empty(),"bad size")
	bad = old_profile.duplicate(true)
	bad.skeleton_path = ^"Missing"
	check(not v.validate(bad).errors.is_empty(),"bad rig")
	bad = old_profile.duplicate(true)
	bad.required_sockets = PackedStringArray(["invalid"])
	check(not v.validate(bad).errors.is_empty(),"bad socket")
	for cycle in 2:
		for id in NAMES:
			var p = load("res://characters/"+id+".tres")
			v.play_action("walk",0.,.8,true)
			v.animation.seek(.43,true)
			var expected_phase = .43 / v.animation.current_animation_length
			var t := Time.get_ticks_usec()
			check(actor.switch_profile(p),id+" "+str(v.report))
			print(id," ",Time.get_ticks_usec()-t," us ",v.report)
			check_costume(actor, id)
			check(actor.camera==camera and actor.position==Vector3(2,0,3) and actor.velocity==Vector3(1,0,-1),"actor state")
			check(v.profile==p and v.animation==actor.animation and v.get_child_count(true)==1,"stale subtree")
			check(v.current=="walk" and absf(v.animation.current_animation_position-expected_phase*v.animation.current_animation_length)<.001,"phase")
			check(v.animation.get_animation("Walk").get_track_count()==26,"lost tracks")
			check(item.get_parent() is BoneAttachment3D and item.get_parent().get_parent()==v.skeleton,"socket rebind")
			for action in ["walk","run","jump"]:
				check(v.play_action(action,0.,1.,true),"play "+action)
				var a := v.socket_transform("left_foot").origin
				v.animation.seek(v.animation.current_animation_length*.32,true)
				var b := v.socket_transform("left_foot").origin
				check(b.is_finite() and a.distance_to(b)>.01,id+" movement "+action)
			v.stop_action()
			v.skeleton.reset_bone_poses()
			var start := v.socket_transform("left_hand").origin
			var upper := v.skeleton.to_global(v.skeleton.get_bone_global_pose(v.bone("LeftUpperArm")).origin)
			var goal := upper+Vector3(-.12,-.13,-.23)
			check(v.reach_hand("left",goal) and v.socket_transform("left_hand").origin.distance_to(goal)<.002,"hand IK "+id)
			v.reach_hand("left",goal,0.)
			check(v.socket_transform("left_hand").origin.distance_to(start)<.001,"release")
			var head := v.socket_transform("head")
			check(v.look_at_target(head.origin+Vector3.RIGHT) and not v.socket_transform("head").basis.is_equal_approx(head.basis),"look")
			v.look_at_target(head.origin,0.)
			check(v.socket_transform("head").is_equal_approx(head),"head release")
			if id=="temple_keeper":check(v.play_action("appear"),"native ghost animation")
	var foot = old_profile.duplicate(true)
	foot.plant_feet = true
	foot.actions.erase("run")
	foot.required_actions = PackedStringArray(["walk"])
	foot.capsule_height = 1.77
	foot.camera_height = 1.6
	check(actor.switch_profile(foot) and is_equal_approx(actor.capsule.height,1.77),"dimensions")
	check(v.play_action("run") and v.current=="walk","run fallback")
	v.stop_action()
	v.skeleton.reset_bone_poses()
	var ground := StaticBody3D.new()
	ground.position = actor.position-Vector3.UP*.44
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(4,1,4)
	ground.add_child(shape)
	root.add_child(ground)
	for i in 5:await physics_frame
	check(v._feet.targets.size()==2,"floor samples")
	var point: Vector3 = v._feet.targets.left
	check(v.solve_limb("left",false,point,1.) and v.socket_transform("left_foot").origin.distance_to(point)<.005,"ankle IK")
	check(v.detach_item("left_hand")==item and item.get_parent()==v,"detach")
	actor.free()
	ground.free()
	var spirits = preload("res://scenes/systems/town_apparitions.tscn").instantiate()
	root.add_child(spirits)
	var ghost = spirits.get_node("FerryWorker")
	ghost.set_night_active(true)
	ghost.started = true
	ghost.figure.show()
	ghost.set_manifestation(.42)
	var swapped = ghost.visual.switch_profile(old_profile)
	check(swapped,"ghost swap "+str(ghost.visual.report))
	check(ghost.night_active and ghost.started and ghost.figure.visible and ghost.pigments.size()>0,"rebind spirit")
	check(is_equal_approx(ghost.pigments[0].get_shader_parameter("manifestation"),.42),"retained opacity")
	spirits.free()
	print("Character checks ",count," failed ",failures)
	quit(int(failures>0))
