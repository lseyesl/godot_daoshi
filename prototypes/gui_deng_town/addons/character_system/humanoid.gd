@tool
extends RefCounted
## Translate between profile names and rig names without changing imported data.
const Metrics = preload("metrics.gd")
const Limbs = preload("limbs.gd")
const ALIASES := {"Shoulder":"clavicle","UpperArm":"upperarm","LowerArm":"forearm","Hand":"hand",
	"UpperLeg":"thigh","LowerLeg":"shin","Foot":"foot","Toes":"toes"}

static func mapping(rig: Skeleton3D, custom: BoneMap) -> BoneMap:
	var map := BoneMap.new()
	map.profile = SkeletonProfileHumanoid.new()
	var lookup := {}
	for i in rig.get_bone_count():
		var name := rig.get_bone_name(i)
		lookup[name.to_lower().replace("_","").replace(".","")] = name
	for i in map.profile.bone_size:
		var role := map.profile.get_bone_name(i)
		var key := role.to_lower()
		var alias := "pelvis" if role=="Hips" else key
		for side in ["Left","Right"]:
			var limb := role.trim_prefix(side)
			if limb!=role and ALIASES.has(limb):
				alias = ALIASES[limb]+side[0].to_lower()
		var bone: StringName = lookup.get(key,lookup.get(alias,""))
		if custom and custom.profile and custom.profile.find_bone(role)>=0:
			var explicit := custom.get_skeleton_bone_name(role)
			if not explicit.is_empty():bone = explicit
		if not bone.is_empty():map.set_skeleton_bone_name(role,bone)
	return map

static func extent(rig: Skeleton3D,map: BoneMap) -> float:
	var head := rig.find_bone(map.get_skeleton_bone_name("Head"))
	var foot := rig.find_bone(map.get_skeleton_bone_name("LeftFoot"))
	if head<0 or foot<0:return 1.
	return maxf(.001,rig.get_bone_global_rest(head).origin.distance_to(rig.get_bone_global_rest(foot).origin))

static func rotation(rig: Skeleton3D,idx: int) -> Quaternion:
	if idx<0:return Quaternion.IDENTITY
	return rig.get_bone_global_rest(idx).basis.orthonormalized().get_rotation_quaternion()

# Convert local keys through both rest frames. Position deltas scale with rig size.
static func retarget(source: Skeleton3D, source_map: BoneMap, target: Skeleton3D, target_map: BoneMap,
		path: NodePath, library: AnimationLibrary, issues: PackedStringArray, align_arms:=true) -> AnimationLibrary:
	var output := AnimationLibrary.new()
	var ratio := extent(target,target_map)/extent(source,source_map)
	for name in library.get_animation_list():
		var clip := library.get_animation(name).duplicate() as Animation
		for i in range(clip.get_track_count()-1,-1,-1):
			var from := clip.track_get_path(i)
			if from.get_subname_count()!=1 or clip.track_get_type(i) not in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D]:
				issues.append("Unsupported track %s/%s"%[name,from])
				clip.remove_track(i)
				continue
			var bone := from.get_subname(0)
			var role := source_map.find_profile_bone_name(bone)
			var src := source.find_bone(bone)
			var dst := target.find_bone(target_map.get_skeleton_bone_name(role)) if role!=&"" else -1
			if dst<0 and src>=0 and role in [&"UpperChest",&"Chest"] and clip.track_get_type(i)==Animation.TYPE_ROTATION_3D:
				# Fold missing torso links after converting their parent to its new rest frame.
				clip.remove_track(i)
				continue
			if src<0 or dst<0:
				issues.append("Missing bone %s for %s"%[bone,name])
				clip.remove_track(i)
				continue
			clip.track_set_path(i,NodePath("%s:%s"%[path,target.get_bone_name(dst)]))
			var parent := rotation(target,target.get_bone_parent(dst)).inverse()*rotation(source,source.get_bone_parent(src))
			var frame := rotation(source,src).inverse()*rotation(target,dst)
			if align_arms and role in [&"LeftUpperArm",&"RightUpperArm"]:
				var elbow := String(role).replace("Upper","Lower")
				var a := source.find_bone(source_map.get_skeleton_bone_name(elbow))
				var b := target.find_bone(target_map.get_skeleton_bone_name(elbow))
				if a>=0 and b>=0:
					var from_arm := source.get_bone_global_rest(a).origin-source.get_bone_global_rest(src).origin
					var to_arm := target.get_bone_global_rest(b).origin-target.get_bone_global_rest(dst).origin
					if to_arm.angle_to(from_arm)>deg_to_rad(20.):
						frame = rotation(source,src).inverse()*Quaternion(to_arm.normalized(),from_arm.normalized())*rotation(target,dst)
			for j in clip.track_get_key_count(i):
				var value = clip.track_get_key_value(i,j)
				if clip.track_get_type(i)==Animation.TYPE_ROTATION_3D:
					clip.track_set_key_value(i,j,(parent*value*frame).normalized())
				else:
					var delta: Vector3 = value-source.get_bone_rest(src).origin
					clip.track_set_key_value(i,j,target.get_bone_rest(dst).origin+parent*delta*ratio)
		for role in ["Chest","UpperChest"]:
			if target_map.get_skeleton_bone_name(role)!=&"":continue
			var src := source.find_bone(source_map.get_skeleton_bone_name(role))
			if src<0:continue
			var parent := source.get_bone_parent(src)
			while parent>=0:
				var parent_role := source_map.find_profile_bone_name(source.get_bone_name(parent))
				if parent_role!=&"":
					var dst := target.find_bone(target_map.get_skeleton_bone_name(parent_role))
					if dst>=0:
						fold_rotation(library.get_animation(name),clip,source,src,target,dst,path)
						break
				parent = source.get_bone_parent(parent)
		if clip.get_track_count()>0:output.add_animation(name,clip)
	return output

static func locate(root: Node, path: NodePath, type: String) -> Node:
	if not path.is_empty():
		var n := root.get_node_or_null(path)
		return n if n and n.is_class(type) else null
	if root.is_class(type):return root
	var found := root.find_children("*",type,true,false)
	return found[0] if found.size()==1 else null

static func prepare(p, report: Dictionary) -> Dictionary:
	var errors: PackedStringArray = report.errors
	var warnings: PackedStringArray = report.warnings
	if not p or not p.model_scene:
		errors.append("Missing model_scene")
		return {}
	if p.capsule_height<2.*p.capsule_radius or p.capsule_radius<=0. or p.model_scale<=0. or p.camera_height<=0.:
		errors.append("Invalid scale, capsule or camera dimensions")
		return {}
	var root: Node = p.model_scene.instantiate()
	var asset := root as Node3D
	if not asset:
		if root:root.free()
		errors.append("Model root must be Node3D")
		return {}
	var rig := locate(asset,p.skeleton_path,"Skeleton3D") as Skeleton3D
	if not rig:
		errors.append("Specify one Skeleton3D")
		asset.free()
		return {}
	var map := mapping(rig,p.bone_map)
	for i in map.profile.bone_size:
		var role := map.profile.get_bone_name(i)
		var name := map.get_skeleton_bone_name(role)
		if name!=&"" and rig.find_bone(name)<0:errors.append("Unknown bone "+String(name))
	var metrics := Metrics.measure(asset,rig,map,p)
	report.metrics = metrics
	if p.auto_fit:Metrics.fit(p,metrics,errors)
	if not errors.is_empty():
		asset.free()
		return {}
	if rig.get_bone_count()==0:errors.append("Empty skeleton")
	if p.source_scene and p.source_scene!=p.model_scene and p.library:
		for role in ["Hips","Head","LeftUpperArm","LeftLowerArm","LeftHand","RightUpperArm","RightLowerArm","RightHand","LeftUpperLeg","LeftLowerLeg","LeftFoot","RightUpperLeg","RightLowerLeg","RightFoot"]:
			var actual := map.get_skeleton_bone_name(role)
			if actual==&"" or rig.find_bone(actual)<0:errors.append("Required retarget bone "+role)
		if not errors.is_empty():
			asset.free()
			return {}
	var player := locate(asset,p.player_path,"AnimationPlayer") as AnimationPlayer
	if not player:
		if not p.player_path.is_empty() or asset.find_children("*","AnimationPlayer",true,false).size()>1:
			errors.append("Specify one AnimationPlayer")
		player = AnimationPlayer.new()
		asset.add_child(player)
	var base := player.get_node_or_null(player.root_node)
	if not base:
		errors.append("Invalid AnimationPlayer root")
		asset.free()
		return {}
	var library: AnimationLibrary = p.library
	if library and p.source_scene and p.source_scene!=p.model_scene:
		var ref: Node = p.source_scene.instantiate()
		var source := locate(ref,NodePath(),"Skeleton3D") as Skeleton3D
		if not source:
			errors.append("No unique source skeleton")
		else:
			var src_map := mapping(source,p.source_map)
			check_limbs(source,src_map,errors)
			library = retarget(source,src_map,rig,map,base.get_path_to(rig),library,warnings,p.align_arms)
		ref.free()
	if p.auto_fit or p.motion or (library and p.source_scene):check_limbs(rig,map,errors)
	var curves := {}
	if library:
		if player.has_animation_library(""):
			var native := player.get_animation_library("")
			player.remove_animation_library("")
			if not player.has_animation_library("native"):player.add_animation_library("native",native)
		player.add_animation_library("",library)
	var fitted:bool = not p.motion and (p.walk_clearance != Vector2.ZERO or p.run_clearance != Vector2.ZERO)
	if p.motion or fitted or p.gait_seed != 0 or not p.pose_adjustments.is_empty():
		var libraries := {}
		var changed := {}
		var extracted := {}
		for action in p.actions:
			var key:String = p.actions[action]
			if not player.has_animation(key):continue
			var gait:bool = action in ["walk","run"]
			var clearance := Vector2.ZERO
			if fitted and gait:
				clearance = p.walk_clearance if action == "walk" else p.run_clearance
			var vary:bool = gait and p.gait_seed != 0
			if vary or clearance != Vector2.ZERO:
				for alias in p.actions:
					if alias not in ["walk", "run"] and p.actions[alias] == key:
						vary = false
						clearance = Vector2.ZERO
			if not vary and clearance == Vector2.ZERO and not p.motion and p.pose_adjustments.is_empty():continue
			var extract:bool = p.motion and p.motion.root_motion and gait
			var loop:int = player.get_animation(key).loop_mode
			if p.motion and p.motion.loops.has(action):
				loop = Animation.LOOP_LINEAR if p.motion.loops[action] else Animation.LOOP_NONE
			if key in changed:
				if changed[key]!=[loop,extract]:errors.append("Conflicting settings for "+key)
				if extract and extracted.has(key):curves[action] = extracted[key]
				continue
			var clip := player.get_animation(key).duplicate() as Animation
			clip.loop_mode = loop
			if vary:
				vary_gait(clip, player.get_animation(key), map, p.gait_seed)
			if extract:
				var curve := p.motion.extract(clip,map.get_skeleton_bone_name("Root"),metrics.skeleton_scale) as PackedVector2Array
				if curve.is_empty():errors.append("Missing travelling Root track "+key)
				curves[action] = curve
				extracted[key] = curve
			for role in p.pose_adjustments:
				if map.profile.find_bone(role)<0 or map.get_skeleton_bone_name(role)==&"":
					errors.append("Unknown correction "+role)
					continue
				var path := NodePath("%s:%s"%[base.get_path_to(rig),map.get_skeleton_bone_name(role)])
				var track := clip.find_track(path,Animation.TYPE_ROTATION_3D)
				if track<0:
					track = clip.add_track(Animation.TYPE_ROTATION_3D)
					clip.track_set_path(track,path)
					clip.track_insert_key(track,0.,rig.get_bone_rest(rig.find_bone(map.get_skeleton_bone_name(role))).basis.get_rotation_quaternion())
				var correction := Quaternion.from_euler(p.pose_adjustments[role]*(PI/180.))
				for j in clip.track_get_key_count(track):
					clip.track_set_key_value(track,j,(clip.track_get_key_value(track,j)*correction).normalized())
			if clearance != Vector2.ZERO:
				fit_sleeves(clip, rig, map, base.get_path_to(rig), clearance, action == "run")
			var slot := player.find_animation_library(player.get_animation(key))
			if not libraries.has(slot):libraries[slot] = player.get_animation_library(slot).duplicate()
			var local:AnimationLibrary = libraries[slot]
			var entry := key.get_file()
			local.remove_animation(entry)
			local.add_animation(entry,clip)
			changed[key] = [loop,extract]
		for slot in libraries:
			player.remove_animation_library(slot)
			player.add_animation_library(slot,libraries[slot])
	var valid := {}
	for action in p.actions:
		var clip: String = p.actions[action]
		if not player.has_animation(clip):
			warnings.append("Unavailable action "+action)
			continue
		var anim := player.get_animation(clip)
		var ok := anim.get_track_count()>0
		for i in anim.get_track_count():
			var path := anim.track_get_path(i)
			var node := base.get_node_or_null(NodePath(path.get_concatenated_names()))
			if not node or (node is Skeleton3D and path.get_subname_count()==1 and node.find_bone(path.get_subname(0))<0):
				errors.append("Unresolved track %s/%s"%[clip,path])
				ok = false
		if ok: valid[action] = clip
	for action in p.required_actions:
		if not valid.has(action):errors.append("Required action "+action)
	for socket in p.sockets:
		var role: String = p.sockets[socket]
		if map.profile.find_bone(role)<0 or rig.find_bone(map.get_skeleton_bone_name(role))<0:
			warnings.append("Missing socket "+socket)
	for socket in p.required_sockets:
		if not p.sockets.has(socket) or warnings.has("Missing socket "+socket):errors.append("Required socket "+socket)
	report.bones = rig.get_bone_count()
	report.actions = valid.keys()
	report.height = metrics.height if metrics.height>0 else extent(rig,map)*p.model_scale
	if absf(report.height-p.capsule_height)>.42:warnings.append("Check head-foot span vs capsule")
	if not errors.is_empty():
		asset.free()
		return {}
	return {"asset":asset,"rig":rig,"map":map,"player":player,"actions":valid,"curves":curves}

static func check_limbs(rig:Skeleton3D,map:BoneMap,errors:PackedStringArray):
	for side in ["Left","Right"]:
		for part in ["Leg","Arm"]:
			var upper := rig.find_bone(map.get_skeleton_bone_name(side+"Upper"+part))
			var lower := rig.find_bone(map.get_skeleton_bone_name(side+"Lower"+part))
			var tip := rig.find_bone(map.get_skeleton_bone_name(side+("Hand" if part=="Arm" else "Foot")))
			if not Limbs.ancestor(rig,tip,lower) or not Limbs.ancestor(rig,lower,upper):
				errors.append("Invalid limb hierarchy "+side+part)

# Compose a missing spine joint in the destination ancestor's rest frame at
# the union of both key timelines. Preserve animated motion on the ancestor.
static func fold_rotation(original:Animation,clip:Animation,src:Skeleton3D,i:int,dst:Skeleton3D,j:int,path:NodePath):
	for track in original.get_track_count():
		var from := original.track_get_path(track)
		if original.track_get_type(track)!=Animation.TYPE_ROTATION_3D or from.get_subname_count()!=1 or from.get_subname(0)!=src.get_bone_name(i):continue
		var to := NodePath("%s:%s"%[path,dst.get_bone_name(j)])
		var idx := clip.find_track(to,Animation.TYPE_ROTATION_3D)
		var times := {}
		if idx<0:
			idx = clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(idx,to)
			clip.track_insert_key(idx,0.,dst.get_bone_rest(j).basis.get_rotation_quaternion())
		for k in clip.track_get_key_count(idx):times[clip.track_get_key_time(idx,k)] = true
		for k in original.track_get_key_count(track):times[original.track_get_key_time(track,k)] = true
		var before := rotation(dst,j).inverse()*rotation(src,src.get_bone_parent(i))
		var after := rotation(src,i).inverse()*rotation(dst,j)
		for t in times:
			times[t] = (clip.rotation_track_interpolate(idx,t)*before*original.rotation_track_interpolate(track,t)*after).normalized()
		for t in times:clip.track_insert_key(idx,t,times[t])
		return

# Sample the immutable clip. Use one set of coefficients on both sides and
# across gaits, so swapping actions does not change the character's bearing.
static func vary_gait(clip: Animation, source: Animation, map: BoneMap, seed_value: int) -> void:
	if clip.length <= 0.0 or clip.loop_mode != Animation.LOOP_LINEAR:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var amplitude := rng.randf_range(-0.09, 0.09)
	var lag := rng.randf_range(-0.025, 0.025)
	var twist := rng.randf_range(-0.12, 0.12)
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var path := clip.track_get_path(track)
		if path.get_subname_count() != 1 or clip.track_get_key_count(track) < 2:
			continue
		var role := map.find_profile_bone_name(path.get_subname(0))
		var torso := role in [&"Spine", &"Chest", &"UpperChest"]
		if not torso and role not in [&"LeftShoulder", &"RightShoulder", &"LeftUpperArm", &"RightUpperArm", &"LeftLowerArm", &"RightLowerArm"]:
			continue
		var shift := lag * (0.45 if torso else 1.0)
		var gain := twist if torso else amplitude
		for j in clip.track_get_key_count(track):
			var t := fposmod(clip.track_get_key_time(track, j) / clip.length + shift, 1.0)
			var q := source.rotation_track_interpolate(track, t * clip.length)
			var other := source.rotation_track_interpolate(track, fposmod(t + 0.5, 1.0) * clip.length)
			# Half the difference between opposite strides isolates swing from rest orientation.
			clip.track_set_key_value(track, j, q.slerp(other, -0.5 * gain).normalized())

# Bake once on the private clip, in skeleton space. Keep bone lengths, roll,
# key times and lower-body tracks intact even with different bind axes.
static func fit_sleeves(clip:Animation, rig:Skeleton3D, map:BoneMap, path:NodePath, degrees:Vector2, running:bool):
	var tracks := {}
	for i in rig.get_bone_count():
		tracks[i] = clip.find_track(NodePath("%s:%s" % [path,rig.get_bone_name(i)]), Animation.TYPE_ROTATION_3D)
	for side in ["Left", "Right"]:
		for joint in ["UpperArm", "LowerArm"]:
			var bone := rig.find_bone(map.get_skeleton_bone_name(side + joint))
			if bone < 0 or tracks[bone] < 0:continue
			var axis := Vector3.UP if running and joint == "LowerArm" else Vector3.BACK
			var angle := degrees.x if joint == "UpperArm" else degrees.y
			var spread := Quaternion(axis, deg_to_rad(angle if side == "Left" else -angle))
			var track:int = tracks[bone]
			for j in clip.track_get_key_count(track):
				var time := clip.track_get_key_time(track,j)
				var parent := rig.get_bone_parent(bone)
				var basis := Quaternion.IDENTITY
				while parent >= 0:
					var idx:int = tracks[parent]
					var q := clip.rotation_track_interpolate(idx,time) if idx >= 0 else rig.get_bone_rest(parent).basis.get_rotation_quaternion()
					basis = q * basis
					parent = rig.get_bone_parent(parent)
				var local:Quaternion = clip.track_get_key_value(track,j)
				clip.track_set_key_value(track,j,(basis.inverse()*spread*basis*local).normalized())
