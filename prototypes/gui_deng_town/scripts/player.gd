extends CharacterBody3D

const SKIN := preload("res://assets/shen-zhao.glb")
const CLIPS := preload("res://assets/shen-zhao-locomotion-library.res")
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
const WALK := 1.05
const RUN := 2.85
const MOUSE_LOOK_SENSITIVITY := 0.0032
const STICK_LOOK_SPEED := Vector2(2.8, 2.1)

var camera := Camera3D.new()
var orbit_yaw := 0.0
var orbit_pitch := -0.16
var model: Node3D
var animation: AnimationPlayer
var camera_radius := SphereShape3D.new()
var jump_time := -1.0
var launched := false
var landed := false
var spawn := Vector3.ZERO
var playback_enabled := true
var foot_sound: AudioStreamPlayer3D
var gear_sound: AudioStreamPlayer3D
var step_distance := 0.0
var gear_cooldown := 0.0
var last_step := -1

func _ready() -> void:
	collision_layer=2
	collision_mask=1
	floor_snap_length=.22
	floor_max_angle=deg_to_rad(47)
	floor_stop_on_slope=true
	var capsule := CapsuleShape3D.new()
	capsule.radius=.29
	capsule.height=1.64
	var body := CollisionShape3D.new()
	body.shape=capsule
	body.position.y=.82
	add_child(body)
	model=SKIN.instantiate()
	model.name="ShenZhao"
	model.rotation.y=PI
	add_child(model)
	animation=model.find_children("*","AnimationPlayer",true,false)[0]
	animation.remove_animation_library("")
	animation.add_animation_library("",CLIPS)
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

func idle() -> void:
	animation.speed_scale = 1.0
	animation.play("Jump")
	animation.seek(0,true)
	animation.pause()

func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_Q) or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_RIGHT_SHOULDER):
		shoulder_target*=-1.
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		rotate_camera(event.relative * MOUSE_LOOK_SENSITIVITY)

func rotate_camera(motion: Vector2) -> void:
	orbit_yaw = wrapf(orbit_yaw - motion.x, -PI, PI)
	orbit_pitch = clampf(orbit_pitch - motion.y, -.83, .38)

var unease:=false
var shoulder:=1.
var shoulder_target:=1.
var reach:=3.

func update_camera() -> void:
	var interior=AUDIO.INN_ROOM.has_point(global_position)
	var lane=global_position.z<15 and global_position.z>-22 and absf(global_position.x)<9
	var hill=global_position.x>28
	var length=1.8 if interior else (2.2 if lane else (3.2 if hill else 3.))
	var angle=55. if interior else (58. if lane else (65. if hill else 62.))
	if unease:
		angle=51.
		length=1.68
	elif velocity.length()>3.8:angle+=3.
	var response=1.-exp(-8.*get_physics_process_delta_time())
	reach=lerpf(reach,length,response)
	shoulder=lerpf(shoulder,shoulder_target,response)
	camera.fov=lerpf(camera.fov,angle,response)
	var pivot:=global_position+Vector3.UP*1.48
	var orbit:=Basis(Vector3.UP,orbit_yaw)*Basis(Vector3.RIGHT,orbit_pitch)
	var boom:=orbit*Vector3(.57*shoulder,.27,reach)
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=camera_radius
	query.transform=Transform3D(Basis.IDENTITY,pivot)
	query.motion=boom
	query.collision_mask=1
	var limits:=get_world_3d().direct_space_state.cast_motion(query)
	var fraction:=1.0 if limits.is_empty() else maxf(.065,limits[0]-.019)
	camera.global_position=pivot+boom*fraction
	camera.look_at(pivot+orbit*Vector3(.47*shoulder,0,-1.3),Vector3.UP)

func reset_at(target: Vector3) -> void:
	global_position=target
	velocity=Vector3.ZERO
	jump_time=-1
	launched=false
	landed=false
	step_distance = 0.
	gear_cooldown = 0.
	foot_sound.stop()
	gear_sound.stop()
	idle()

func _physics_process(delta: float) -> void:
	if not playback_enabled:
		return
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	# A gentle response near the centre leaves full speed at the edge of the stick.
	rotate_camera(look * look.length() * STICK_LOOK_SPEED * delta)
	var axes := Input.get_vector("strafe_left", "strafe_right", "move_forward", "move_back")
	var moving := not axes.is_zero_approx()
	var direction:=Basis(Vector3.UP,orbit_yaw)*Vector3(axes.x,0,axes.y)
	var running:=Input.is_action_pressed("run")
	var on_ground:=is_on_floor()
	var angle_before := model.rotation.y
	gear_cooldown = maxf(gear_cooldown - delta, 0.)
	if Input.is_action_just_pressed("jump") and on_ground and jump_time<0:
		jump_time=0
		launched=false
		landed=false
		animation.speed_scale = 1.0
		animation.play("Jump",.07)
	if jump_time>=0:
		jump_time+=delta
		if not launched and jump_time>=11.0/30.0:
			play_foot(PUSH_OFF[surface_at_feet()], -16.)
			play_gear(-17.)
			step_distance = 0.
			velocity.y=3.27
			launched=true
		elif not on_ground:
			velocity.y-=9.8*delta
		elif launched and not landed:
			animation.seek(31.0/30.0,true)
			jump_time=31.0/30.0
			landed=true
		if landed and jump_time>=44.0/30.0:
			jump_time=-1
			idle()
	elif not on_ground:
		velocity.y-=9.8*delta
	var speed:=RUN if running else WALK
	if jump_time>=0 and not launched:
		speed*=.38
	var target:=direction*speed
	velocity.x=move_toward(velocity.x,target.x,delta*9.0)
	velocity.z=move_toward(velocity.z,target.z,delta*9.0)
	if moving:
		model.rotation.y=lerp_angle(model.rotation.y,atan2(direction.x,direction.z),minf(1,delta*13))
	if jump_time<0:
		if moving:
			var clip:="Run" if running else "Walk"
			animation.speed_scale = axes.length()
			if animation.current_animation!=clip or not animation.is_playing():
				animation.play(clip,.13)
		elif animation.is_playing():
			idle()
	var impact_speed := -velocity.y
	move_and_slide()
	if is_on_floor():
		if not on_ground and impact_speed > 1.5:
			play_foot(LANDING[surface_at_feet()], lerpf(-16., -8., clampf(impact_speed / 6., 0., 1.)))
			play_gear(-17.)
			step_distance = 0.
		elif jump_time < 0. and moving:
			var travel := get_position_delta()
			step_distance += Vector2(travel.x, travel.z).length()
			var stride := .94 if running else .54
			if step_distance >= stride:
				step_distance = fmod(step_distance, stride)
				play_step(running)
		elif not moving:
			step_distance = 0.
		if moving and absf(angle_difference(angle_before, model.rotation.y)) > .16:
			play_gear(-26.)
	if global_position.y < -3.0:
		reset_at(spawn)
	update_camera()


func surface_at_feet() -> StringName:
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
