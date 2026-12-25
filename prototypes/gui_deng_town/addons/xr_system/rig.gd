extends XROrigin3D
## Optional OpenXR origin. The host supplies a physics body as parent.
var head:Camera3D
var hands:Array[Node3D]=[]
var mock_trackers:Array[XRControllerTracker]=[]
var gloves:Array[Node3D]=[]
var simulated:=false
var runtime:OpenXRInterface
var old_vsync:int
var height:=1.56
var centered:=false
var focused:=false
var axis:=Vector2.ZERO

func start(mock:bool,scale_factor:=.9)->bool:
	simulated=mock
	if not mock:
		runtime=XRServer.find_interface("OpenXR") as OpenXRInterface
		if DisplayServer.get_name()=="headless" or not runtime:return false
		if not runtime.is_initialized() and not runtime.initialize():return false
		if runtime.get_view_count()!=2:return false
		runtime.set_render_target_size_multiplier(clampf(scale_factor,.65,1.))
		old_vsync=DisplayServer.window_get_vsync_mode()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		XRServer.primary_interface=runtime
		get_viewport().use_xr=true
	head=Camera3D.new() if simulated else XRCamera3D.new()
	head.name="Head"
	head.near=.045
	head.far=400.
	add_child(head)
	if simulated:head.position.y=height
	head.make_current()
	for side in ["left_hand","right_hand"]:
		var hand=XRController3D.new()
		hand.name=side
		if simulated:
			var mock_hand=XRControllerTracker.new()
			mock_hand.name="guideng_%s_%s"%[side,get_instance_id()]
			mock_hand.hand=XRPositionalTracker.TRACKER_HAND_LEFT if side=="left_hand" else XRPositionalTracker.TRACKER_HAND_RIGHT
			mock_trackers.append(mock_hand)
			XRServer.add_tracker(mock_hand)
			hand.tracker=mock_hand.name
		else:hand.tracker=side
		hand.pose=&"aim"
		add_child(hand)
		hands.append(hand)
		var glove=create_hand(side)
		hand.add_child(glove)
		gloves.append(glove)
	if simulated:pose_mock_hands()
	set_current(true)
	return true

func create_hand(side):
	return load("res://addons/godot-xr-tools/hands/scenes/lowpoly/%s_tac_glove_low.tscn"%side.get_slice("_",0)).instantiate()

func pose_mock_hands():
	for i in 2:
		var pose=head.transform*Transform3D(Basis.IDENTITY,Vector3((i*2-1)*.26,-.155,-.46))
		mock_trackers[i].set_pose(&"aim",pose,Vector3.ZERO,Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		hands[i].transform=pose

func refresh_focus()->bool:
	focused=simulated or runtime.get_session_state()==OpenXRInterface.SESSION_STATE_FOCUSED
	if focused and not centered:recenter()
	return focused

func recenter():
	var offset=head.position
	position=Vector3(0,height,0)-basis*offset
	centered=true

func snap(angle:float):
	var pivot=head.global_position
	rotate_y(angle)
	global_position+=pivot-head.global_position

func heading()->float:
	var z=head.global_basis.z
	return atan2(z.x,z.z)

func _exit_tree():
	for tracker in mock_trackers:XRServer.remove_tracker(tracker)
	if not simulated and head:
		get_viewport().use_xr=false
		DisplayServer.window_set_vsync_mode(old_vsync)

func providers(host:CharacterBody3D,shape:CollisionShape3D):
	var endpoint=load("res://addons/xr_system/providers.gd").new()
	endpoint.host=host
	endpoint.shape=shape
	add_child(endpoint)
	return endpoint
