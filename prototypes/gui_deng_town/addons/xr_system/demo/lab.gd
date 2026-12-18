extends Node3D
var rig=preload("../rig.gd").new()
var pickup
var prop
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
	if rig.simulated:$Legend.text+="  /  G   Grab and release"
	motion=rig.providers(player,shape)
	pickup=load("res://addons/godot-xr-tools/functions/function_pickup.tscn").instantiate()
	pickup.grab_collision_mask=4
	pickup.ranged_collision_mask=4
	rig.hands[1].add_child(pickup)
	prop=load("res://addons/godot-xr-tools/objects/pickable.gd").new()
	prop.name="TestBlock"
	prop.collision_layer=4
	prop.collision_mask=1
	prop.freeze=true
	prop.release_mode=prop.ReleaseMode.UNFROZEN
	var collider=CollisionShape3D.new()
	collider.shape=BoxShape3D.new()
	collider.shape.size=Vector3.ONE*.13
	prop.add_child(collider)
	var visual=MeshInstance3D.new()
	visual.mesh=BoxMesh.new()
	visual.mesh.size=collider.shape.size
	visual.material_override=StandardMaterial3D.new()
	visual.material_override.albedo_color=Color("9e4021")
	prop.add_child(visual)
	add_child(prop)
	prop.position=Vector3(.22,1.395,-.436)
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

func _input(event):
	if rig.simulated and event is InputEventKey and event.keycode==KEY_G and not event.echo:
		rig.mock_trackers[1].set_input("grip",1.0 if event.pressed else 0.0)
