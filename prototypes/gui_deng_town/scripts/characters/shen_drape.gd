extends SkeletonModifier3D
## GNM garment offsets in skeleton space, after feet and ritual arm IK.
## Only helper positions change. The original limb bases and phase stay intact.
const PARTS = ["Sleeve", "Cuff", "HemFront", "HemBack", "Sash"]
const PERIOD = [0., 1./30., 1./18., 1./10.]
var ids := PackedInt32Array()
var rest := PackedVector3Array()
var poses := PackedVector3Array()
var offsets := PackedVector3Array()
var arms := PackedInt32Array()
var hands := PackedInt32Array()
var knees := PackedInt32Array()
var feet := PackedInt32Array()
var hips := PackedInt32Array()
var detail
var last_yaw := 0.
var elapsed := 0.
var samples := 0
var fresh := true
var last_frame := -1

func _ready():
	var rig := get_skeleton()
	for side in [".L",".R"]:
		arms.append(rig.find_bone("Forearm"+side))
		hands.append(rig.find_bone("Hand"+side))
		knees.append(rig.find_bone("Shin"+side))
		feet.append(rig.find_bone("Foot"+side))
		hips.append(rig.find_bone("Thigh"+side))
		for part in PARTS:
			var id := rig.find_bone(part+side)
			assert(id >= 0)
			ids.append(id)
			rest.append(rig.get_bone_rest(id).origin)
	poses = rest.duplicate()
	offsets.resize(ids.size())
	visibility_changed.connect(sync_visibility)
	sync_visibility()

func sync_visibility():
	active = is_visible_in_tree()
	fresh = true
	elapsed = 0.

func _process_modification():
	var rig := get_skeleton()
	# Physics and render callbacks may evaluate this rig in the same frame.
	var frame := Engine.get_process_frames()
	var advance := frame != last_frame
	if advance:
		last_frame = frame
		elapsed += get_process_delta_time()
	var period:float = PERIOD[detail.level]
	if fresh or (advance and elapsed + .000001 >= period):
		var dt := clampf(elapsed, .001, .1)
		elapsed = 0.
		samples += 1
		var yaw := rig.global_basis.get_euler().y
		var turn := 0. if fresh else clampf(angle_difference(last_yaw,yaw)/dt,-4.,4.)
		last_yaw = yaw
		for side in 2:
			var start := side*5
			var sign_x := 1. if side==0 else -1.
			var forearm := (rig.get_bone_global_pose(hands[side]).origin-rig.get_bone_global_pose(arms[side]).origin).normalized()
			var thigh := (rig.get_bone_global_pose(knees[side]).origin-rig.get_bone_global_pose(hips[side]).origin).normalized()
			var shin := (rig.get_bone_global_pose(feet[side]).origin-rig.get_bone_global_pose(knees[side]).origin).normalized()
			var bend := 1.-smoothstep(.05,.76,thigh.dot(shin))
			var lift := smoothstep(-.94,.05,forearm.y)
			var drop := Vector3(.003*sign_x, -.004-.015*lift, -.009*forearm.z)
			var sweep := clampf(thigh.z,-.8,.8)
			# Use a smaller response at the elbow and along the split seam.
			set_offset(rig,start,drop*.55,dt,19.)
			set_offset(rig,start+1,drop,dt,16.)
			set_offset(rig,start+2,Vector3(sign_x*.004, .009*absf(sweep), .006+.013*sweep),dt,14.)
			set_offset(rig,start+3,Vector3(sign_x*.004, .008*absf(sweep), -.006+.013*sweep),dt,12.)
			# Keep clearance instantaneous at high flexion. Damping this
			# component lets the trailing calf catch the rear edge in a sprint.
			var frame_leg := rig.get_bone_global_pose(rig.get_bone_parent(ids[start+3])).basis.inverse()
			poses[start+3] += frame_leg*Vector3(sign_x*.026,.095,-.018)*bend
			poses[start+2] += frame_leg*Vector3(0,.018,.036)*smoothstep(.22,.72,sweep)
			# The bag on the right hip is wider than the bell on the left.
			var trim := Vector3(sign_x*.004-turn*.0015, -.003*absf(sweep),
				.008+.013*maxf(sweep,0.)+sign_x*turn*.0015)
			if side==1:
				trim += Vector3(-.006,0,.019+.012*absf(sweep))
			set_offset(rig,start+4,trim,dt,10.)
		fresh = false
	# SkeletonModifier3D resets poses after skinning. Replay cached local
	# translations on intervening frames to avoid a rest-pose flash.
	for i in ids.size():
		rig.set_bone_pose_position(ids[i],poses[i])

func set_offset(rig:Skeleton3D, i:int, target:Vector3, dt:float, rate:float):
	offsets[i] = target if fresh else offsets[i].lerp(target,1.-exp(-dt*rate))
	var parent := rig.get_bone_parent(ids[i])
	poses[i] = rest[i]+rig.get_bone_global_pose(parent).basis.inverse()*offsets[i]
