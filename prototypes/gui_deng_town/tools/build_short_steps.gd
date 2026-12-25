extends SceneTree
## Rebuild the independent B motion library from the artisan's rest pose.
const Limbs = preload("res://addons/character_system/limbs.gd")
const SCALE := 1.62
var rig:Skeleton3D
var path:NodePath

func _initialize():call_deferred("build")

func build():
	var model := preload("res://assets/spirits/paper-artisan.glb").instantiate()
	root.add_child(model)
	model.scale = Vector3.ONE*SCALE
	rig = model.find_children("*","Skeleton3D",true,false)[0]
	path = model.get_path_to(rig)
	var library := AnimationLibrary.new()
	library.add_animation("Still",make("idle",2.,0.))
	library.add_animation("QuietStep",make("walk",1.12,.90))
	library.add_animation("Hurry",make("run",.72,1.68))
	library.add_animation("Hop",make("jump",1.2,0.))
	var result := ResourceSaver.save(library,"res://characters/short_steps.res")
	model.free()
	quit(result)

func turn(name:String,angle:float):
	var idx := rig.find_bone(name)
	var frame := rig.get_bone_global_pose(rig.get_bone_parent(idx)).basis.get_rotation_quaternion()
	rig.set_bone_pose_rotation(idx,(frame.inverse()*Quaternion(Vector3.RIGHT,angle)*frame*rig.get_bone_pose_rotation(idx)).normalized())

func pose(action:String,t:float,distance:float):
	rig.reset_bone_poses()
	var run := action=="run"
	var gait := distance>0.
	var bob := (.09 if run else .057)+(.026 if run else .018)*cos(TAU*2.*t)
	var crouch := 0.
	var air := 0.
	if action=="jump":
		crouch = maxf(0.,1.-absf(t-.14)/.11)**2+maxf(0.,1.-absf(t-.79)/.13)**2
		air = sin(PI*clampf((t-.225)/.5,0.,1.))
	var pelvis := rig.find_bone("pelvis")
	var drop := bob if gait else .014+.14*crouch
	rig.set_bone_pose_position(pelvis,rig.get_bone_pose_position(pelvis)-Vector3.UP*drop/SCALE)
	turn("spine",(.19 if run else .055)+.3*crouch+.012*sin(t*TAU))
	for side in ["L","R"]:
		var u := fposmod(t+(.5 if side=="R" else 0.),1.)
		var stance := .38 if run else .56
		var swing := clampf((u-stance)/(1.-stance),0.,1.)
		var reach := distance*stance*.5
		var z := reach-distance*u if u<=stance else lerpf(-reach,reach,smoothstep(0.,1.,swing))
		var lift := sin(PI*swing)*(.21 if run else .098) if gait else .105*air
		var foot := rig.find_bone("foot."+side)
		var shin := rig.find_bone("shin."+side)
		var rest := rig.get_bone_global_rest(foot)
		var goal := rig.to_global(rest.origin)+Vector3(0,lift,z-.08*air)
		Limbs.solve(rig,rig.find_bone("thigh."+side),shin,foot,goal,Vector3.BACK,1.)
		rig.set_bone_pose_rotation(foot,(rig.get_bone_global_pose(shin).basis.inverse()*rest.basis).get_rotation_quaternion())
		turn("upper_arm."+side,cos(TAU*u)*(.64 if run else .39) if gait else .44*crouch-.93*air)
		turn("forearm."+side,-.93 if run else -.18-.25*air)

func make(action:String,seconds:float,distance:float) -> Animation:
	var clip := Animation.new()
	clip.length = seconds
	if action!="jump":clip.loop_mode = Animation.LOOP_LINEAR
	var tracks := {}
	for i in rig.get_bone_count():
		var bone := rig.get_bone_name(i)
		if bone in [&"root",&"pelvis"]:
			if bone==&"root" and distance==0.:continue
			tracks[i] = clip.add_track(Animation.TYPE_POSITION_3D)
		elif not bone.begins_with("fingers"):
			tracks[i] = clip.add_track(Animation.TYPE_ROTATION_3D)
		else:continue
		clip.track_set_path(tracks[i],NodePath("%s:%s"%[path,bone]))
	for frame in 41:
		var t := frame/40.
		pose(action,t,distance)
		for i in tracks:
			if clip.track_get_type(tracks[i])==Animation.TYPE_ROTATION_3D:
				clip.track_insert_key(tracks[i],seconds*t,rig.get_bone_pose_rotation(i))
			else:
				var delta := distance*t/SCALE if rig.get_bone_name(i)==&"root" else 0.
				clip.track_insert_key(tracks[i],seconds*t,rig.get_bone_pose_position(i)+Vector3.BACK*delta)
	return clip
