extends XROrigin3D
## Optional OpenXR origin. The host supplies a physics body as parent.
var head:Camera3D
var hands:Array[Node3D]=[]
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
		var hand:Node3D=Node3D.new() if simulated else XRController3D.new()
		hand.name=side
		if not simulated:
			hand.tracker=side
			hand.pose=&"aim"
		add_child(hand)
		hands.append(hand)
	set_current(true)
	return true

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
	if not simulated and head:
		get_viewport().use_xr=false
		DisplayServer.window_set_vsync_mode(old_vsync)
