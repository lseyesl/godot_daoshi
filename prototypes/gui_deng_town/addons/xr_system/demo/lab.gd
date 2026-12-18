extends Node3D
var rig=preload("../rig.gd").new()
var motion
var player=CharacterBody3D.new()
func _ready():
	player.collision_layer=2
	add_child(player)
	var shape=CollisionShape3D.new()
	shape.shape=CapsuleShape3D.new()
	shape.shape.height=1.7
	shape.shape.radius=.27
	shape.position.y=.85
	player.add_child(shape)
	player.add_child(rig)
	if not rig.start(not "--pcvr" in OS.get_cmdline_user_args()):rig.start(true)
	motion=rig.providers(player,shape)
	var plugin=ConfigFile.new()
	if plugin.load("res://addons/godot-xr-tools/plugin.cfg")!=OK or plugin.get_value("plugin","version")!="4.5.2":
		push_error("XR Tools version mismatch")
		return
	print("XR lab 4.5.2 ",rig.simulated)

func _physics_process(dt):
	if rig.simulated or not motion:return
	if not rig.refresh_focus():
		motion.cancel()
		return
	var axis=motion.walk(dt)
	var target=motion.steer(dt,rig.hands[1].get_vector2("primary"),player.is_on_floor())
	if target.is_finite():player.global_position=target
	if motion.aiming:axis=Vector2.ZERO
	player.velocity=Basis(Vector3.UP,rig.heading())*Vector3(axis.x*2.,-1.,axis.y*2.)
	player.move_and_slide()
