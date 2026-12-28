extends CharacterBody3D

const Visual = preload("res://addons/character_system/visual.gd")
const Profile = preload("res://addons/character_system/profile.gd")
@export var character_profile: Profile = preload("res://characters/shen_zhao.tres")
var body := CollisionShape3D.new()
var capsule := CapsuleShape3D.new()
const AUDIO := preload("res://scripts/town_audio.gd")
const GEAR := preload("res://assets/foley/gear.ogg")
const STEPS := {
	&"stone": [
		preload("res://assets/foley/stone-step-1.ogg"),
		preload("res://assets/foley/stone-step-2.ogg"),
		preload("res://assets/foley/stone-step-3.ogg"),
		preload("res://assets/foley/stone-step-4.ogg"),
	],
	&"wood": [
		preload("res://assets/foley/wood-step-1.ogg"),
		preload("res://assets/foley/wood-step-2.ogg"),
		preload("res://assets/foley/wood-step-3.ogg"),
		preload("res://assets/foley/wood-step-4.ogg"),
	],
	&"earth": [
		preload("res://assets/foley/earth-step-1.ogg"),
		preload("res://assets/foley/earth-step-2.ogg"),
		preload("res://assets/foley/earth-step-3.ogg"),
		preload("res://assets/foley/earth-step-4.ogg"),
	],
}
const PUSH_OFF := {
	&"stone": preload("res://assets/foley/stone-push.ogg"),
	&"wood": preload("res://assets/foley/wood-push.ogg"),
	&"earth": preload("res://assets/foley/earth-push.ogg"),
}
const LANDING := {
	&"stone": preload("res://assets/foley/stone-land.ogg"),
	&"wood": preload("res://assets/foley/wood-land.ogg"),
	&"earth": preload("res://assets/foley/earth-land.ogg"),
}
signal foot_contact(side:String)
var jump_duration := 1.
var gait_phase := 0.
var gait_key := ""
const MOUSE_LOOK_SENSITIVITY := 0.0032
const STICK_LOOK_SPEED := Vector2(2.8, 2.1)

var vessel:Node3D
var room
var in_dwelling:=false
var camera := Camera3D.new()
var xr
var allow_views:=false
var first_person:=false
var shoulder_fov:=64.
var previous_visibility:=true

func desktop_eye()->bool:
	return allow_views and first_person and xr==null

# Only physical inspection uses the cone. Voices can address a turned back.
func looking_at_item(point:Vector3,retained:bool)->bool:
	if not desktop_eye():return true
	var offset=point-camera.global_position
	var limit=45. if retained else 35.
	return camera.is_position_in_frustum(point) and -camera.global_basis.z.dot(offset.normalized())>=cos(deg_to_rad(limit))

func set_first_person(enabled:bool):
	if not allow_views or first_person==enabled:return
	if enabled:
		shoulder_fov=camera.fov
		previous_visibility=model.visible
	first_person=enabled
	model.visible=false if enabled else previous_visibility
	camera.fov=76. if enabled else shoulder_fov
	if not enabled:orbit_pitch=clampf(orbit_pitch,-.83,.38)
	update_camera()
	camera.reset_physics_interpolation()

var orbit_yaw := 0.0
var orbit_pitch := -0.16
var model := Visual.new()
var animation: AnimationPlayer
var camera_radius := SphereShape3D.new()
var jump_block_until:=-1
var jump_time := -1.0
var launched := false
var landed := false
var spawn := Vector3.ZERO
var playback_enabled := true
var foot_sound: AudioStreamPlayer3D
var gear_sound: AudioStreamPlayer3D
var gear_cooldown := 0.0
var last_step := -1

func _ready() -> void:
	collision_layer=2
	collision_mask=1
	floor_snap_length=.22
	floor_max_angle=deg_to_rad(47)
	floor_stop_on_slope=true
	body.shape = capsule
	add_child(body)
	model.name = "ShenZhao"
	model.rotation.y = PI
	model.profile = character_profile
	model.replaced.connect(_bind_visual)
	add_child(model)
	if not model.active:
		push_error(str(model.report))
		set_physics_process(false)
		return
	idle()
	foot_sound = AUDIO.emitter(self, "Footsteps", Vector3.UP * .08, 7., 2.6)
	gear_sound = AUDIO.emitter(self, "ClothAndBelt", Vector3.UP * .96, 6., 2.)
	gear_sound.stream = GEAR
	camera_radius.radius=.17
	camera.fov=64
	camera.near=.055
	camera.name="ShoulderCamera"
	add_child(camera)
	camera.top_level=true
	camera.make_current()
	update_camera()

# A transient condition only on a fresh main-town arrival. Resting helps,
# walking is always safe and sprinting still lets the player escape.
const BREATH_SECONDS=10.
var breath_left:=0.
var return_pose

func begin_return(fresh:bool):
	breath_left=BREATH_SECONDS if fresh else 0.
	if return_pose:
		return_pose.age=0.
		return_pose.exertion=breath_left/BREATH_SECONDS
		return_pose.active=fresh and not xr
	if face and not xr:
		if fresh:face.set_expression("spent",1.,0.)
		elif face.active=="spent":face.set_expression("neutral",1.,0.)

func recover_breath(delta:float,moving:bool,running:bool)->float:
	if breath_left<=0.:return 1.
	var rate=1.6 if not moving else (.66 if running else 1.)
	breath_left=maxf(0.,breath_left-delta*rate)
	var strain=smoothstep(0.,BREATH_SECONDS,breath_left)
	if return_pose:
		return_pose.age+=delta
		return_pose.exertion=strain
		return_pose.active=not xr and strain>0. and jump_time<0.
	if face and face.active=="spent" and breath_left<3.:
		face.set_expression("neutral",1.,3.)
	# Never change physical tracking, camera pose, jump range or input bindings.
	if xr or jump_time>=0.:return 1.
	return 1.-strain*(.28 if running else .16)

var face
var robe: ShaderMaterial

func follow_dialogue(track):
	if not face or xr:return
	face.speech = 0.
	if track.active and not track.paused and track.cursor > 0 and track.cursor < track.events.size():
		var cue: Dictionary = track.events[track.cursor-1]
		if str(cue.event).begins_with("沈照　"):
			face.speak_line("doubt",track.elapsed-cue.at,track.events[track.cursor].at-cue.at,.38)
			return
	if face.active=="spent" and not track.active:return
	if face.active != "neutral":face.set_expression("neutral",1.,.22)


func _fit_robe() -> void:
	robe = null
	if character_profile.model_scene != preload("res://assets/actors_runtime/shen-zhao.scn"):
		return
	for part: MeshInstance3D in model.skin.find_children("*", "MeshInstance3D", true, false):
		for surface in part.mesh.get_surface_count():
			var fabric := part.get_active_material(surface) as StandardMaterial3D
			if not fabric or not fabric.resource_name.begins_with("Blue-grey robe"):
				continue
			if not robe:
				robe = ShaderMaterial.new()
				robe.shader = preload("res://assets/travel_robe.gdshader")
				robe.set_shader_parameter("cloth", fabric.albedo_texture)
			part.set_surface_override_material(surface, robe)

func _bind_visual():
	character_profile = model.active
	return_pose=null
	if face:
		face.free()
		face = null
	if character_profile.model_scene == preload("res://assets/actors_runtime/shen-zhao.scn"):
		return_pose=preload("return_pose.gd").new()
		return_pose.setup(model)
		model.skeleton.add_child(return_pose)
		var drape = preload("res://scripts/characters/shen_drape.gd").new()
		drape.name = "ShenDrape"
		drape.detail = model.skin.get_node("Detail")
		model.skeleton.add_child(drape)
		var driver = preload("res://scripts/characters/innkeeper_expressions.gd").new()
		if driver.bind(model.skin.find_child("SpiritFace",true,false)):
			face = driver
			add_child(driver)
		else:
			driver.free()
			push_error("Shen Zhao facial channels missing")
	_fit_robe()
	animation = model.animation
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	var duration := model.duration("jump")
	if jump_time>=0.:
		jump_time = jump_time/jump_duration*duration if duration>0. else -1.
	jump_duration = maxf(duration,.001)
	gait_key = ""
	capsule.radius = model.settings.capsule_radius
	capsule.height = model.settings.capsule_height
	body.position.y = capsule.height*.5

func switch_profile(value,motion=null) -> bool:
	return model.switch_profile(value,motion)

func switch_motion(motion) -> bool:
	return model.switch_motion(motion)

func idle() -> void:
	model.play_action("idle",0.,1.,true)

func _unhandled_input(event: InputEvent) -> void:
	if xr and not xr.simulated:return
	if allow_views and event.is_action_pressed("toggle_pov"):
		set_first_person(not first_person)
		return
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_Q) or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_RIGHT_SHOULDER):
		if not first_person:shoulder_target*=-1.
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		rotate_camera(event.relative * MOUSE_LOOK_SENSITIVITY)

var look_factor:=1.
func rotate_camera(motion: Vector2) -> void:
	motion*=look_factor
	orbit_yaw = wrapf(orbit_yaw - motion.x, -PI, PI)
	orbit_pitch = clampf(orbit_pitch - motion.y, -1.42 if first_person else -.83, 1.42 if first_person else .38)

var unease:=false
var shoulder:=1.
var shoulder_target:=1.
var reach:=3.
var clearance:=1.
var lift:=0.

func update_camera() -> void:
	if xr:return
	if first_person:
		var eye:=global_position+Vector3.UP*minf(capsule.height-.065,model.settings.camera_height+.08)
		camera.global_transform=Transform3D(Basis(Vector3.UP,orbit_yaw)*Basis(Vector3.RIGHT,orbit_pitch),eye)
		return
	var interior=room.contains(global_position) if room else AUDIO.INN_ROOM.has_point(global_position)
	interior=interior or in_dwelling
	var lane=global_position.z<15 and global_position.z>-22 and absf(global_position.x)<9
	var hill=global_position.x>28
	var length=1.34 if in_dwelling else 1.8 if interior else (2.2 if lane else (3.2 if hill else 3.))
	var angle=65. if in_dwelling else 55. if interior else (58. if lane else (65. if hill else 62.))
	if vessel:
		length=5.6
		orbit_pitch=minf(orbit_pitch,.09)
	elif unease:
		angle=51.
		length=1.68
	elif velocity.length()>3.8:angle+=3.
	var response=1.-exp(-8.*get_physics_process_delta_time())
	reach=lerpf(reach,length,response)
	shoulder=lerpf(shoulder,shoulder_target,response)
	camera.fov=lerpf(camera.fov,angle,response)
	var pivot:=global_position+Vector3.UP*model.settings.camera_height
	var orbit:=Basis(Vector3.UP,orbit_yaw)*Basis(Vector3.RIGHT,orbit_pitch)
	var boom:=orbit*Vector3(model.settings.shoulder*shoulder,.27,reach)
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=camera_radius
	query.transform=Transform3D(Basis.IDENTITY,pivot)
	query.collision_mask=1 | (1<<19)
	# Probe above the near obstruction before accepting a face-filling close-up.
	var safe:=safe_boom(query,boom)
	var elevated_view:=0.
	var wanted:=0.
	if safe*boom.length()<1.45 and not interior:
		wanted=1.-smoothstep(.72,1.45,safe*boom.length())
	lift=maxf(wanted,lerpf(lift,wanted,response))
	if lift>.001:
		var elevated:=boom.lerp(orbit*Vector3(model.settings.shoulder*shoulder,0.,.73)+Vector3.UP*.56,lift)
		var high:=safe_boom(query,elevated)
		if elevated.length()*high>boom.length()*safe:
			elevated_view=lift
			boom=elevated
			safe=high
	clearance=minf(safe,lerpf(clearance,safe,response))
	camera.global_position=pivot+boom*clearance
	# Preserve the player's forward sightline when the boom folds above a wall.
	var aim:=pivot+orbit*Vector3(model.settings.shoulder*(.47/.57)*shoulder,0,-1.3)
	var ahead:=pivot+orbit*Vector3(.12*shoulder,.14,-1.3)
	camera.look_at(aim.lerp(ahead,elevated_view),Vector3.UP)

func safe_boom(query:PhysicsShapeQueryParameters3D,motion:Vector3)->float:
	query.motion=motion
	var limits:=get_world_3d().direct_space_state.cast_motion(query)
	return 1. if limits.is_empty() else maxf(0.,limits[0]-.019)

func reset_at(target: Vector3) -> void:
	if vessel:
		vessel.moor()
		vessel=null
	clearance=1.
	lift=0.
	global_position=target
	velocity=Vector3.ZERO
	jump_time=-1
	launched=false
	landed=false
	gait_key = ""
	gear_cooldown = 0.
	foot_sound.stop()
	gear_sound.stop()
	idle()

func _physics_process(delta: float) -> void:
	if not playback_enabled:
		return
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	# A gentle response near the centre leaves full speed at the edge of the stick.
	if xr and not xr.simulated:orbit_yaw=xr.heading()
	else:rotate_camera(look * look.length() * STICK_LOOK_SPEED * delta)
	var axes := Input.get_vector("strafe_left", "strafe_right", "move_forward", "move_back")
	if xr and not xr.simulated:axes=xr.axis
	if vessel:
		vessel.pilot(self,axes,delta)
		update_camera()
		return
	var moving := not axes.is_zero_approx()
	var direction:=Basis(Vector3.UP,orbit_yaw)*Vector3(axes.x,0,axes.y)
	var running:bool=Input.is_action_pressed("run") and (not xr or xr.simulated)
	var on_ground:=is_on_floor()
	var angle_before := model.rotation.y
	gear_cooldown = maxf(gear_cooldown - delta, 0.)
	var skip_jump=Engine.get_physics_frames()<=jump_block_until
	if not skip_jump and (not xr or xr.simulated) and Input.is_action_just_pressed("jump") and on_ground and jump_time<0 and model.actions.has("jump"):
		jump_time=0
		launched=false
		landed=false
		model.play_action("jump",.07,1.,true)
	if jump_time>=0:
		jump_time+=delta
		if not launched and jump_time>=jump_duration*model.motion.takeoff:
			play_foot(PUSH_OFF[surface_at_feet()], -16.)
			play_gear(-17.)
			gait_key = ""
			velocity.y=model.motion.impulse
			launched=true
		elif not on_ground:
			velocity.y-=9.8*delta
		elif launched and not landed:
			if model.current=="jump":animation.seek(animation.current_animation_length*model.motion.landing,true)
			jump_time=jump_duration*model.motion.landing
			landed=true
		if landed and jump_time>=jump_duration:
			landed = false
			launched = false
			jump_time=-1
			idle()
	elif not on_ground:
		velocity.y-=9.8*delta
	var effort:=recover_breath(delta,moving,running)
	var desired := "run" if running else "walk"
	if jump_time<0:
		if moving:
			model.play_action(desired,.13,axes.length()*effort)
		elif model.current in ["walk","run"]:
			idle()
	var phase := 0.
	if moving and model.current in ["walk","run"]:
		phase = animation.current_animation_position/animation.current_animation_length
	else:gait_key = ""
	var speed := model.pace(desired,phase,delta*axes.length()*effort if jump_time<0 else 0.)*effort
	if jump_time>=0 and not launched:speed *= model.motion.windup_speed
	var target := direction*speed
	if model.curves.has(model.current) and moving:
		velocity.x = target.x
		velocity.z = target.z
	else:
		velocity.x=move_toward(velocity.x,target.x,delta*9.0)
		velocity.z=move_toward(velocity.z,target.z,delta*9.0)
	if moving:
		model.rotation.y=lerp_angle(model.rotation.y,atan2(direction.x,direction.z),minf(1,delta*13))
	var impact_speed := -velocity.y
	move_and_slide()
	if is_on_floor():
		if not on_ground and impact_speed > 1.5:
			play_foot(LANDING[surface_at_feet()], lerpf(-16., -8., clampf(impact_speed / 6., 0., 1.)))
			play_gear(-17.)
			gait_key = ""
		elif jump_time < 0. and moving:
			var key := model.current
			if gait_key!=key:
				gait_key = key
				gait_phase = phase-.00001
			if model.motion.contacts.has(key) and get_position_delta().length_squared()>.0000001:
				var pair:Vector2 = model.motion.contacts[key]
				for i in 2:
					var contact := pair[i]
					if (gait_phase<contact and phase>=contact) or (phase<gait_phase and (contact>gait_phase or contact<=phase)):
						foot_contact.emit("left" if i==0 else "right")
						play_step(key=="run")
			gait_phase = phase
		elif not moving:
			gait_key = ""
		if moving and absf(angle_difference(angle_before, model.rotation.y)) > .16:
			play_gear(-26.)
	if global_position.y < -3.0:
		reset_at(spawn)
	update_camera()


func surface_at_feet() -> StringName:
	if in_dwelling:return &"wood"
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * .22, global_position - Vector3.UP * .30, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var part: Node = hit.get("collider")
	while is_instance_valid(part):
		var id := String(part.get_meta("module_id", ""))
		if id.begins_with("floor_") or part.name == &"FerryWaitingShelter":
			return &"wood"
		if id in ["earth", "bank"] or part.name.begins_with("Ground_") or part.name.begins_with("Collision_"):
			return &"earth"
		if not id.is_empty():
			return &"stone"
		part = part.get_parent()
	return &"stone"


func play_step(running: bool) -> void:
	var variants: Array = STEPS[surface_at_feet()]
	var index := randi_range(0, variants.size() - (2 if last_step >= 0 else 1))
	if last_step >= 0 and index >= last_step:
		index += 1
	last_step = index
	play_foot(variants[index], -11. if running else -17.)
	play_gear(-22. if running else -28.)


func play_foot(stream: AudioStream, gain: float) -> void:
	foot_sound.stream = stream
	foot_sound.pitch_scale = randf_range(.91, 1.06)
	foot_sound.volume_db = gain
	foot_sound.play()


func play_gear(gain: float) -> void:
	if gear_cooldown > 0.:
		return
	gear_sound.pitch_scale = randf_range(.85, 1.09)
	gear_sound.volume_db = gain
	gear_sound.play()
	gear_cooldown = .27
