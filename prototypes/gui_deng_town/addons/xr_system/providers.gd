extends XRToolsPlayerBody
## Provider endpoint only. Never run the upstream capsule solver alongside Player.
var direct:=XRToolsMovementDirect.new()
var turner:=XRToolsMovementTurn.new()
var arc=preload("res://addons/godot-xr-tools/functions/function_teleport.tscn").instantiate()
var clearance=preload("comfort.gd").new()
var rig
var host:CharacterBody3D
var shape:CollisionShape3D
var aiming:=false
var landing:=Vector3.INF
var accepted:=Vector3.INF

func _ready():
	collision_layer=0
	collision_mask=0
	set_physics_process(false)
	rig=get_parent()
	direct.max_speed=1.
	direct.strafe=true
	rig.hands[0].add_child(direct)
	turner.turn_mode=XRToolsMovementTurn.TurnMode.SNAP
	turner.step_turn_delay=0.
	turner.step_turn_angle=30.
	rig.hands[1].add_child(turner)
	arc.strength=2.25
	arc.teleport_button_action="guideng_teleport"
	arc.rotation_action="guideng_no_rotation"
	arc.collision_mask=host.collision_mask
	arc.valid_teleport_mask=host.collision_mask
	arc.player_height=shape.shape.height
	arc.player_radius=shape.shape.radius
	arc.max_slope=rad_to_deg(host.floor_max_angle)
	rig.hands[1].add_child(arc)
	arc.player_body=self
	arc.set_physics_process(false)

func rotate_player(angle:float):
	rig.snap(-angle)

func teleport(target:Transform3D)->void:
	var checked=clearance.destination(host,shape,target.origin)
	if checked.is_finite() and checked.distance_to(landing)<.15:accepted=checked

func walk(dt:float)->Vector2:
	ground_control_velocity=Vector2.ZERO
	direct.physics_movement(dt,self,false)
	return Vector2(ground_control_velocity.x,-ground_control_velocity.y)

func cancel():
	aiming=false
	landing=Vector3.INF
	arc.can_teleport=false
	arc.is_teleporting=false
	arc.get_node("Target").hide()
	arc.get_node("Teleport").hide()

func steer(dt:float,stick:Vector2,grounded:bool)->Vector3:
	var tracker=XRServer.get_tracker(rig.hands[1].tracker)
	accepted=Vector3.INF
	if not tracker:
		cancel()
		return accepted
	var push=stick.y>.65 and absf(stick.x)<.5
	if push and grounded:
		aiming=true
		tracker.set_input(arc.teleport_button_action,true)
		arc._physics_process(dt)
		landing=clearance.destination(host,shape,arc.last_target_transform.origin) if arc.can_teleport else Vector3.INF
		if not landing.is_finite():
			arc.can_teleport=false
			arc.get_node("Target").hide()
			arc.get_node("Teleport").get_surface_override_material(0).set_shader_parameter("mix_color",arc.cant_teleport_color)
	elif aiming:
		tracker.set_input(arc.teleport_button_action,false)
		if grounded and stick.length()<.32:arc._physics_process(dt)
		cancel()
	else:
		turner.physics_movement(dt,self,false)
	return accepted
