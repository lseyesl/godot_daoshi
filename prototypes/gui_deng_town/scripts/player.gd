extends CharacterBody3D

const SKIN := preload("res://assets/shen-zhao.glb")
const CLIPS := preload("res://assets/shen-zhao-locomotion-library.res")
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
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		rotate_camera(event.relative * MOUSE_LOOK_SENSITIVITY)

func rotate_camera(motion: Vector2) -> void:
	orbit_yaw = wrapf(orbit_yaw - motion.x, -PI, PI)
	orbit_pitch = clampf(orbit_pitch - motion.y, -.83, .38)

func update_camera() -> void:
	var pivot:=global_position+Vector3.UP*1.48
	var orbit:=Basis(Vector3.UP,orbit_yaw)*Basis(Vector3.RIGHT,orbit_pitch)
	var boom:=orbit*Vector3(.57,.27,3.12)
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=camera_radius
	query.transform=Transform3D(Basis.IDENTITY,pivot)
	query.motion=boom
	query.collision_mask=1
	var limits:=get_world_3d().direct_space_state.cast_motion(query)
	var fraction:=1.0 if limits.is_empty() else maxf(.065,limits[0]-.019)
	camera.global_position=pivot+boom*fraction
	camera.look_at(pivot+orbit*Vector3(.47,0,-1.3),Vector3.UP)

func reset_at(target: Vector3) -> void:
	global_position=target
	velocity=Vector3.ZERO
	jump_time=-1
	launched=false
	landed=false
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
	if Input.is_action_just_pressed("jump") and on_ground and jump_time<0:
		jump_time=0
		launched=false
		landed=false
		animation.speed_scale = 1.0
		animation.play("Jump",.07)
	if jump_time>=0:
		jump_time+=delta
		if not launched and jump_time>=11.0/30.0:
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
	move_and_slide()
	if global_position.y < -3.0:
		reset_at(spawn)
	update_camera()
