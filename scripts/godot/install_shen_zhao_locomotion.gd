extends SceneTree
## Install a calibrated A_run or A_walk and retain the other production clips.
## Run from the Gui Deng Town project with: -- <retargeted.glb> <calibration.json> <output.res>

const MODEL := "res://assets/shen-zhao.glb"
const LIBRARY := "res://assets/shen-zhao-locomotion-library.res"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3:
		push_error("Expected a retargeted GLB, calibration JSON and separate output .res")
		quit(2)
		return
	quit(0 if _install(args[0], args[1], args[2]) == OK else 1)


func _install(source_path: String, calibration_path: String, output: String) -> Error:
	if output.get_extension() != "res" or _absolute(output) == _absolute(LIBRARY):
		return _fail("Write the combined library to a separate .res before replacing the production asset")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(calibration_path))
	if not data is Dictionary or not data.get("source_action") in ["A_run", "A_walk"]:
		return _fail("Missing A_run or A_walk calibration")
	var action := String(data["source_action"])
	var source_clip := action.trim_prefix("A_")
	var target_clip := source_clip.capitalize()
	var duration := float(data.get("duration_s", 0))
	if duration <= 0.0 or not is_finite(duration):
		return _fail("Invalid playback duration for " + action)
	var frames: Array = data.get("frames", [])
	if frames.size() != 2 or int(frames[1]) <= int(frames[0]):
		return _fail("Invalid source frame range")

	var state := GLTFState.new()
	var doc := GLTFDocument.new()
	if doc.append_from_file(source_path, state) != OK:
		return _fail("Could not read retargeted locomotion GLB")
	var source := doc.generate_scene(state, float(data.get("source_fps", 60)))
	if source == null:
		return _fail("Retargeted locomotion GLB produced no scene")
	root.add_child(source)
	var model := load(MODEL) as PackedScene
	var old_library := load(LIBRARY) as AnimationLibrary
	if model == null or old_library == null or not old_library.has_animation(target_clip):
		return _fail("Expected the current production model and locomotion library")
	var target := model.instantiate()
	root.add_child(target)
	var source_player := _animation_player(source)
	var target_player := _animation_player(target)
	if source_player == null or target_player == null or not source_player.has_animation(source_clip):
		return _fail("Expected a retargeted animation player with " + source_clip + " and a production player")
	var source_rig := _skeleton(source)
	var target_rig := _skeleton(target)
	if source_rig == null or target_rig == null or not _rest_matches(source_rig, target_rig):
		return _fail("Retargeted skeleton does not match the production bind pose")

	var animation := source_player.get_animation(source_clip).duplicate(true) as Animation
	var source_skeleton_path := source_player.get_node(source_player.root_node).get_path_to(source_rig)
	var target_skeleton_path := target_player.get_node(target_player.root_node).get_path_to(target_rig)
	var time_scale := duration / animation.length
	for track in animation.get_track_count():
		var path := animation.track_get_path(track)
		if path.get_concatenated_names() != String(source_skeleton_path) or path.get_subname_count() != 1:
			return _fail("Unexpected retargeted animation track: " + String(path))
		var bone := path.get_subname(0)
		if target_rig.find_bone(bone) < 0:
			return _fail("Retargeted animation targets a missing production bone")
		animation.track_set_path(track, NodePath("%s:%s" % [target_skeleton_path, bone]))
		# Move keys away from untouched neighbours first to preserve key order.
		var count := animation.track_get_key_count(track)
		for i in count:
			var key := count - 1 - i if time_scale > 1.0 else i
			animation.track_set_key_time(track, key, animation.track_get_key_time(track, key) * time_scale)
	animation.length = duration
	animation.step *= time_scale
	animation.resource_name = target_clip
	animation.loop_mode = Animation.LOOP_LINEAR
	animation.set_meta("source_action", action)
	animation.set_meta("target_speed_m_s", float(data.get("target_speed_m_s", 0)))

	var library := AnimationLibrary.new()
	for clip in old_library.get_animation_list():
		library.add_animation(clip, animation if clip == target_clip else old_library.get_animation(clip))
	target_player.remove_animation_library("")
	target_player.add_animation_library("", library)
	source_player.play(source_clip)
	target_player.play(target_clip)
	if not _verify_cycle(source_player, source_rig, target_player, target_rig, (int(frames[1]) - int(frames[0])) * 2):
		return _fail("Installed action differs from the retargeted poses or has an open loop")

	var status := ResourceSaver.save(library, output)
	if status == OK:
		print("Imported %s as %s (%.4f s), matched the source samples and kept the other clips" % [action, target_clip, duration])
	return status


func _verify_cycle(source_player: AnimationPlayer, source: Skeleton3D, target_player: AnimationPlayer, target: Skeleton3D, intervals: int) -> bool:
	var root_bone := target.find_bone("Root")
	var first: Array[Transform3D] = []
	var motion := 0.0
	# Sample the 60 fps source and the intervals between keys after retiming.
	for i in range(intervals + 1):
		var fraction := float(i) / intervals
		source_player.seek(source_player.current_animation_length * fraction, true)
		target_player.seek(target_player.current_animation_length * fraction, true)
		source.force_update_all_bone_transforms()
		target.force_update_all_bone_transforms()
		for bone in target.get_bone_count():
			var pose := target.get_bone_global_pose(bone)
			var src := source.get_bone_global_pose(source.find_bone(target.get_bone_name(bone)))
			if not _pose_matches(pose, src, 0.0001):
				return false
			if i == 0:
				first.append(pose)
			elif i == intervals or bone == root_bone:
				if not _pose_matches(pose, first[bone], 0.001):
					return false
			else:
				motion = maxf(motion, pose.origin.distance_to(first[bone].origin))
	return root_bone >= 0 and motion > 0.1


func _pose_matches(a: Transform3D, b: Transform3D, tolerance: float) -> bool:
	return (a.origin.distance_to(b.origin) < tolerance and
		a.basis.x.distance_to(b.basis.x) < tolerance and a.basis.y.distance_to(b.basis.y) < tolerance and
		a.basis.z.distance_to(b.basis.z) < tolerance)


func _rest_matches(a: Skeleton3D, b: Skeleton3D) -> bool:
	if a.get_bone_count() != b.get_bone_count():
		return false
	for i in a.get_bone_count():
		var j := b.find_bone(a.get_bone_name(i))
		if j == -1 or not _pose_matches(a.get_bone_rest(i), b.get_bone_rest(j), 0.0001):
			return false
		var pa := a.get_bone_parent(i)
		var pb := b.get_bone_parent(j)
		if (pa < 0) != (pb < 0) or (pa >= 0 and a.get_bone_name(pa) != b.get_bone_name(pb)):
			return false
	return true


func _skeleton(model: Node) -> Skeleton3D:
	var nodes := model.find_children("*", "Skeleton3D", true, false)
	return nodes[0] as Skeleton3D if nodes.size() == 1 else null


func _animation_player(model: Node) -> AnimationPlayer:
	var nodes := model.find_children("*", "AnimationPlayer", true, false)
	return nodes[0] as AnimationPlayer if nodes.size() == 1 else null


func _absolute(path: String) -> String:
	return ProjectSettings.globalize_path(path).simplify_path()


func _fail(message: String) -> Error:
	push_error(message)
	return ERR_INVALID_DATA
