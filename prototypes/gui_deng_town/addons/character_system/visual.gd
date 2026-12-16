@tool
extends Node3D
## A stable facing pivot. Only the visual subtree changes on swap.
signal replaced
const Profile = preload("profile.gd")
const Rig = preload("humanoid.gd")
const Limbs = preload("limbs.gd")
const Feet = preload("feet.gd")
@export var profile: Profile:
	get: return active if active else profile
	set(value):
		if is_node_ready():switch_profile(value)
		else:profile = value
@export_tool_button("Validate and rebuild") var rebuild = refresh
const Motion = preload("motion.gd")
var settings: Profile
var motion: Motion
var metrics := {}
var curves := {}
var _speed := 1.
var active: Profile
var report := {}
var skin: Node3D
var skeleton: Skeleton3D
var animation: AnimationPlayer
var mapping: BoneMap
var actions := {}
var current := ""
var _pose := {}
var _attachments := {}
var _feet
var _mount: Node3D
var _overrides: Array[Material] = []

func _ready():
	set_physics_process(false)
	if profile:refresh()

func refresh():
	switch_profile(profile)

func _get_configuration_warnings() -> PackedStringArray:
	if report.is_empty():return ["Select a CharacterProfile."]
	return report.errors+report.warnings

func _prepare(value: Profile, override_motion: Motion = null) -> Dictionary:
	report = {"errors":PackedStringArray(),"warnings":PackedStringArray()}
	var candidate := {}
	if not value:
		report.errors.append("Missing profile")
	else:
		var p := value.duplicate() as Profile
		var selected := override_motion if override_motion else value.motion
		if selected:
			report.errors = selected.issues()
			p.motion = selected
			p.library = selected.library
			p.source_scene = selected.source_scene
			p.source_map = selected.source_map
			p.actions = value.actions.duplicate()
			p.actions.merge(selected.clips,true)
			p.freeze_idle = selected.freeze_idle
		if report.errors.is_empty():candidate = Rig.prepare(p,report)
		if candidate:
			candidate.settings = p
	update_configuration_warnings()
	return candidate

func validate(value: Profile, override_motion: Motion = null) -> Dictionary:
	var candidate := _prepare(value,override_motion)
	if not candidate.is_empty():candidate.asset.free()
	return report

func switch_profile(value: Profile, override_motion: Motion = null) -> bool:
	var candidate := _prepare(value,override_motion)
	if candidate.is_empty():return false
	var progress := 0.
	var speed := 1.
	var playing := false
	if animation and not current.is_empty() and not animation.assigned_animation.is_empty():
		speed = _speed
		playing = animation.is_playing()
		if animation.current_animation_length>0.:
			progress = animation.current_animation_position/animation.current_animation_length
	var previous := current
	current = ""
	_pose.clear()
	for key in _attachments.keys():
		var item = _attachments[key]
		if is_instance_valid(item):
			item.reparent(self,false)
		else:_attachments.erase(key)
	if _mount:
		remove_child(_mount)
		_mount.free()
		_overrides.clear()
	_mount = Node3D.new()
	_mount.name = "Appearance"
	settings = candidate.settings
	motion = settings.motion if settings.motion else Motion.new()
	curves = candidate.curves
	metrics = report.metrics
	_mount.position = settings.offset
	_mount.rotation.y = deg_to_rad(value.yaw)
	_mount.scale = Vector3.ONE*value.model_scale
	skin = candidate.asset
	if value.matte_textures:
		for part: MeshInstance3D in skin.find_children("*","MeshInstance3D",true,false):
			if not part.mesh:continue
			for index in part.mesh.get_surface_count():
				var original := part.get_active_material(index) as StandardMaterial3D
				if original and original.albedo_texture and original.metallic>0.:
					var matte := original.duplicate() as StandardMaterial3D
					matte.metallic = 0.
					_overrides.append(matte)
					part.set_surface_override_material(index,matte)
	skeleton = candidate.rig
	animation = candidate.player
	mapping = candidate.map
	actions = candidate.actions
	active = value
	_mount.add_child(skin)
	add_child(_mount,false,Node.INTERNAL_MODE_BACK)
	_feet = null
	if active.plant_feet and not Engine.is_editor_hint():
		_feet = Feet.new()
		_feet.visual = self
		skeleton.add_child(_feet)
	set_physics_process(_feet!=null)
	for key in _attachments.keys():
		if not attach_item(key,_attachments[key]):_attachments[key].hide()
	if previous!="" and play_action(previous,0.,speed):
		if current!="idle" or not settings.freeze_idle:
			animation.seek(progress*animation.current_animation_length,true)
		if not playing and previous!="idle":animation.pause()
	replaced.emit()
	return true

func play_action(action:String,blend:=.1,speed:=1.,restart:=false) -> bool:
	if not animation:return false
	var chosen := motion.resolve(action,actions)
	if not actions.has(chosen):
		if action in ["walk","run","jump","idle"]:
			if action!="idle" and actions.has("idle"):return play_action("idle")
			animation.stop()
			current = ""
		return false
	_speed = speed
	animation.speed_scale = speed*motion.rates.get(chosen,1.)
	if not restart and current==chosen and (animation.is_playing() or (chosen=="idle" and settings.freeze_idle)):
		return true
	var start_phase := 0.0
	var varied := settings.gait_seed != 0 and chosen in ["walk","run"] and not restart
	if varied and animation.get_animation(actions[chosen]).loop_mode == Animation.LOOP_LINEAR:
		if current in ["walk","run"] and animation.is_playing() and animation.current_animation_length > 0.0:
			# Keep the same support foot when accelerating or slowing down.
			start_phase = animation.current_animation_position / animation.current_animation_length
			if motion.contacts.has(current) and motion.contacts.has(chosen):
				start_phase += motion.contacts[chosen].x - motion.contacts[current].x
		else:
			var rng := RandomNumberGenerator.new()
			rng.seed = settings.gait_seed
			start_phase = (0.5 if rng.randf() > 0.5 else 0.0) + rng.randf_range(-0.09,0.09)
	current = chosen
	animation.play(actions[chosen],motion.blends.get(chosen,blend) if blend>0. else 0.)
	if start_phase != 0.0:
		animation.seek(fposmod(start_phase,1.0)*animation.current_animation_length,true)
	if restart or (chosen=="idle" and settings.freeze_idle):animation.seek(0,true)
	if chosen=="idle" and settings.freeze_idle:animation.pause()
	return true

func stop_action():
	if animation:animation.stop()
	current = ""

func bone(role: String) -> int:
	if not mapping or mapping.profile.find_bone(role)<0:return -1
	var name := mapping.get_skeleton_bone_name(role)
	return skeleton.find_bone(name) if name!=&"" else -1

func socket_index(key:String) -> int:
	return bone(active.sockets.get(key,"")) if active else -1

func socket_transform(key:String) -> Transform3D:
	var i := socket_index(key)
	if i<0:return global_transform
	return skeleton.global_transform*skeleton.get_bone_global_pose(i)*active.socket_offsets.get(key,Transform3D.IDENTITY)

func detach_item(key:String) -> Node3D:
	var item = _attachments.get(key)
	_attachments.erase(key)
	if not is_instance_valid(item):return null
	var parent: Node = item.get_parent()
	if parent is BoneAttachment3D:
		item.reparent(self)
		parent.free()
	return item

func attach_item(key:String,item:Node3D) -> bool:
	var index := socket_index(key)
	if index<0 or not is_instance_valid(item):return false
	var existing = _attachments.find_key(item)
	if existing!=null:detach_item(existing)
	if _attachments.has(key):detach_item(key)
	var socket := BoneAttachment3D.new()
	skeleton.add_child(socket)
	socket.bone_idx = index
	if item.get_parent():item.reparent(socket,false)
	else:socket.add_child(item)
	item.transform = active.socket_offsets.get(key,Transform3D.IDENTITY)
	item.show()
	_attachments[key] = item
	return true

func solve_limb(side:String,arm:bool,world:Vector3,weight:float) -> bool:
	if not active or side not in ["left","right"]:return false
	var prefix := side.capitalize()
	var limb := "Arm" if arm else "Leg"
	var upper := bone(prefix+"Upper"+limb)
	var lower := bone(prefix+"Lower"+limb)
	var end := bone(prefix+("Hand" if arm else "Foot"))
	var pole: Vector3 = active.arm_pole if arm else active.knee_pole
	return Limbs.solve(skeleton,upper,lower,end,world,pole,clampf(weight*active.ik_weight,0.,1.))

func _restore(key:String,indices:Array,weight:float) -> bool:
	if -1 in indices:return false
	if not _pose.has(key):
		if weight<=0.:return false
		_pose[key] = {}
		for i in indices:_pose[key][i] = skeleton.get_bone_pose_rotation(i)
	for i in indices:skeleton.set_bone_pose_rotation(i,_pose[key][i])
	if weight<=0.:
		_pose.erase(key)
		return false
	return true

func reach_hand(side:String,world:Vector3,weight:=1.) -> bool:
	var prefix := side.capitalize()
	if not _restore(side,[bone(prefix+"UpperArm"),bone(prefix+"LowerArm")],weight):return false
	return solve_limb(side,true,world,weight)

func look_at_target(world:Vector3,weight:=1.) -> bool:
	var head := bone("Head")
	if not _restore("head",[head],weight):return false
	var pose := skeleton.get_bone_global_pose(head)
	var rest := skeleton.get_bone_global_rest(head)
	var forward := pose.basis*rest.basis.inverse()*active.head_forward
	Limbs.aim(skeleton,head,forward,skeleton.to_local(world)-pose.origin,weight)
	return true

func _physics_process(_delta):
	if not _feet:return
	_feet.targets.clear()
	if current=="jump":return
	for side in ["left","right"]:
		if motion.contacts.has(current) and motion.stance.has(current) and animation.current_animation_length>0.:
			var phase := animation.current_animation_position/animation.current_animation_length
			var contact:float = motion.contacts[current][0 if side=="left" else 1]
			if fposmod(phase-contact,1.)>=motion.stance[current]:continue
		var key: String = side+"_foot"
		if socket_index(key)<0:continue
		var foot := socket_transform(key).origin
		var query := PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.32,foot-Vector3.UP*.5,active.floor_mask)
		if get_parent() is CollisionObject3D:query.exclude = [get_parent().get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and foot.y-hit.position.y<settings.ankle_height+.12:
			_feet.targets[side] = hit.position+Vector3.UP*settings.ankle_height

func switch_motion(next:Motion) -> bool:
	return switch_profile(active,next)

func duration(action:String) -> float:
	var key := motion.resolve(action,actions)
	if not actions.has(key):return 0.
	return animation.get_animation(actions[key]).length/motion.rates.get(key,1.)

func pace(action:String,phase:float,delta:float) -> float:
	var key := motion.resolve(action,actions)
	var seconds := duration(key)
	if seconds<=0.:return 0.
	if curves.has(key):
		var curve: PackedVector2Array = curves[key]
		if delta<=0.:return curve[-1].y/seconds
		return (Motion.travelled(curve,phase+delta/seconds)-Motion.travelled(curve,phase))/delta
	return motion.speed_for(key,seconds,metrics.leg)
