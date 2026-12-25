extends SceneTree
const Player = preload("res://scripts/player.gd")
const Sets = preload("res://characters/combinations.gd")
var count := 0
var failed := 0
var steps := []
func _initialize():call_deferred("run")

func check(ok:bool,label:String):
	count += 1
	if not ok:
		failed += 1
		push_error(label)

func wait_ticks(n:int):
	for i in n:await physics_frame

const Rig = preload("res://addons/character_system/humanoid.gd")

func synthetic(extra:bool) -> Skeleton3D:
	var s := Skeleton3D.new()
	for name in ["Spine","Chest","UpperChest","LeftUpperArm","Twist","LeftLowerArm","LeftHand","LeftIndexProximal"]:
		if not extra and name in ["UpperChest","Twist"]:continue
		var i := s.add_bone(name)
		if i>0:s.set_bone_parent(i,i-1)
		var pos := Vector3.UP*.1
		if name=="LeftLowerArm":pos = (Vector3.RIGHT if extra else Vector3.DOWN)*.3
		if name=="LeftHand":pos = Vector3.RIGHT*.25
		if name=="Twist":pos = Vector3.ZERO
		s.set_bone_rest(i,Transform3D(Basis.IDENTITY,pos))
	s.reset_bone_poses()
	return s

func rig_checks():
	var source := synthetic(true)
	var dest := synthetic(false)
	var library := AnimationLibrary.new()
	var clip := Animation.new()
	for bone in ["Chest","UpperChest","LeftUpperArm","LeftIndexProximal"]:
		var i := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(i,NodePath("Rig:"+bone))
		clip.track_insert_key(i,0.,Quaternion.IDENTITY)
		clip.track_insert_key(i,1.,Quaternion(Vector3.RIGHT,.2))
	library.add_animation("Pose",clip)
	var target := Rig.retarget(source,Rig.mapping(source,null),dest,Rig.mapping(dest,null),^"Rig",library,PackedStringArray()).get_animation("Pose")
	var chest := target.find_track(^"Rig:Chest",Animation.TYPE_ROTATION_3D)
	var arm := target.find_track(^"Rig:LeftUpperArm",Animation.TYPE_ROTATION_3D)
	check(absf(target.rotation_track_interpolate(chest,1.).get_angle()-.4)<.001,"spine fold")
	check((target.rotation_track_interpolate(arm,0.)*Vector3.DOWN).distance_to(Vector3.RIGHT)<.001,"A/T alignment")
	check(target.find_track(^"Rig:LeftIndexProximal",Animation.TYPE_ROTATION_3D)>=0,"finger track")
	root.add_child(source)
	var tip := source.find_bone("LeftHand")
	var upper := source.find_bone("LeftUpperArm")
	var goal := source.get_bone_global_pose(upper).origin+Vector3(.24,-.15,.15)
	var solved := Rig.Limbs.solve(source,upper,source.find_bone("LeftLowerArm"),tip,goal,Vector3.BACK,1.)
	check(solved and source.get_bone_global_pose(tip).origin.distance_to(goal)<.001,"twist helper IK")
	source.free()
	dest.free()

func run():
	rig_checks()
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(200,1,200)
	floor_body.add_child(shape)
	floor_body.position.y = -.5
	root.add_child(floor_body)
	var player := Player.new()
	root.add_child(player)
	var v := player.model
	var item := Marker3D.new()
	v.attach_item("left_hand",item)
	player.foot_contact.connect(func(side):steps.append(side))
	await wait_ticks(6)
	for m in 2:
		for a in 2:
			var p = Sets.make(m,a)
			p.plant_feet = true
			var start := Time.get_ticks_usec()
			check(player.switch_profile(p),"swap "+str(v.report))
			var elapsed := Time.get_ticks_usec()-start
			var painted={}
			for part in v.skin.find_children("*","MeshInstance3D",true,false):
				for j in part.mesh.get_surface_count():
					var mat=part.get_active_material(j)
					var label=mat.resource_name
					if part.name=="Wardrobe" and mat is StandardMaterial3D:
						# v13 collar colour is baked into the merged untextured
						# surface. The shared 256 px shoulder weave stays textured.
						if not mat.albedo_texture and label=="Pigment":label="Folded collar"
						elif mat.albedo_texture and mat.albedo_texture.get_width()==256:label="Shoulder weave"
					if label in ["Folded collar","Shoulder weave"]:
						painted[label]=true
						check(mat.vertex_color_use_as_albedo and (part.mesh.surface_get_format(j)&Mesh.ARRAY_FORMAT_COLOR)!=0,"missing pigment "+mat.resource_name)
			check(painted.size()==2,"neckline surfaces")
			# v13 includes the folded necklines and fitted temple meshes.
			check(v.metrics.triangles==[6295,5970][m] and v.report.bones==[103,96][m],"geometry")
			check(absf(v.metrics.height-[1.779,1.61][m])<.001 and absf(player.capsule.height-v.metrics.height*.925)<.001,"body")
			check(item.get_parent().get_parent()==v.skeleton and v.settings.camera_height>v.settings.interaction_height,"socket camera")
			player.idle()
			await wait_ticks(6)
			check(v._feet.targets.size()==2 and player.is_on_floor(),"ground")
			var target := v.skeleton.to_global(v.skeleton.get_bone_global_pose(v.bone("LeftUpperArm")).origin)+Vector3(.14,-.15,-.21)
			check(v.reach_hand("left",target) and v.socket_transform("left_hand").origin.distance_to(target)<.002,"reach")
			v.reach_hand("left",target,0.)
			player.playback_enabled = false
			v.play_action("walk",0.,1.,true)
			var contact:float = v.motion.contacts.walk.x
			v.animation.seek(fposmod(contact+.05,1.)*v.animation.current_animation_length,true)
			v.animation.pause()
			await wait_ticks(3)
			check(v._feet.targets.has("left"),"stance IK")
			v.animation.seek(fposmod(contact+.76,1.)*v.animation.current_animation_length,true)
			await wait_ticks(3)
			check(not v._feet.targets.has("left"),"swing free")
			player.idle()
			player.playback_enabled = true
			var speeds := []
			Input.action_press("move_forward")
			for action in ["walk","run"]:
				if action=="run":Input.action_press("run")
				await wait_ticks(24)
				steps.clear()
				var origin := player.position
				await wait_ticks(120)
				var speed := (origin.z-player.position.z)/2.
				speeds.append(snappedf(speed,.001))
				check(v.current==action and absf(speed-v.pace(action,0.,0.))<.012,"speed "+str(speed))
				check(steps.has("left") and steps.has("right"),"contacts "+str(steps))
				check(v.skeleton.get_bone_pose_position(v.bone("Root")).distance_to(v.skeleton.get_bone_rest(v.bone("Root")).origin)<.05,"no double travel")
			Input.action_release("run")
			Input.action_release("move_forward")
			await wait_ticks(28)
			Input.action_press("jump")
			await wait_ticks(1)
			Input.action_release("jump")
			var apex := 0.
			var launch := -1
			var land := -1
			for tick in 110:
				if player.launched and launch<0:launch = tick+1
				if player.landed and land<0:land = tick+1
				apex = maxf(apex,player.position.y)
				await physics_frame
			check(absf(launch/60.-v.duration("jump")*v.motion.takeoff)<.04 and land>launch and apex>.4 and player.is_on_floor() and player.jump_time<0.,"jump")
			print(["A","B"][m],["A","B"][a]," swap_us=",elapsed," walk/run=",speeds," launch/land=",launch,"/",land," apex=",snappedf(apex,.001))
	var prior := v.skin
	var invalid = Sets.MOTIONS[0].duplicate()
	invalid.root_motion = true
	check(not player.switch_motion(invalid) and v.skin==prior,"reject missing root motion")
	var adjusted = Sets.MOTIONS[0].duplicate()
	adjusted.rates["walk"] = 1.4
	adjusted.stride["walk"] = 1.2
	adjusted.scale_by_legs = false
	v.play_action("walk",0.,.8,true)
	v.animation.seek(.37*v.animation.current_animation_length,true)
	check(player.switch_motion(adjusted) and absf(v.animation.current_animation_position/v.animation.current_animation_length-.37)<.001,"normalized transfer")
	check(absf(v.animation.speed_scale-1.12)<.001 and absf(v.pace("walk",0.,0.)*v.duration("walk")-1.2)<.001,"rate stride")
	check(Sets.MODELS[0].motion==null and not Sets.MODELS[0].auto_fit,"profile isolation")
	player.idle()
	Input.action_press("jump")
	await wait_ticks(30)
	Input.action_release("jump")
	var previous_height := player.position.y
	var previous_velocity := player.velocity
	check(player.launched and player.switch_profile(Sets.make(0,1)) and player.position.y==previous_height and player.velocity==previous_velocity,"airborne switch")
	await wait_ticks(95)
	check(player.is_on_floor() and player.jump_time<0. and not player.launched,"airborne recovery")
	var wrong := Sets.MOTIONS[1].duplicate()
	wrong.fallback["walk"] = "run"
	check(not player.switch_motion(wrong),"cyclic fallback")
	var corrected = Sets.make(1,0)
	corrected.pose_adjustments["LeftUpperArm"] = Vector3(8.,0.,0.)
	check(player.switch_profile(corrected) and v.play_action("run"),"pose correction")
	player.foot_sound.stop()
	player.gear_sound.stop()
	await create_timer(.24,true,false,true).timeout
	var detail=v.skin.get_node("Detail")
	while not detail.pending.is_empty():await process_frame
	OS.delay_msec(175)
	player.free()
	floor_body.free()
	print("Matrix checks ",count," failed ",failed)
	quit(int(failed>0))
