extends Node3D
## Aim-space hands. A tool and its grip share the same tracked transform.
const Grip=preload("ritual_grip.gd")
# Anatomical wrist space, degrees per joint. Thumb opposes the curled fingers.
const BELL=[31.6,43.9,22.,80.94,68.48,45.95,80.58,70.83,45.91,81.89,69.77,46.04,79.44,67.55,45.93]
const PEN=[32.42,43.30,21.72,80.98,68.95,46.,81.08,69.06,46.,74.,65.,44.,72.,61.,42.]
const BELL_AXIS=Vector3(-.228,-.073,1)
const PEN_AXIS=Vector3(.142,.283,1)
const BELL_GRIP=Vector3(-.01481,.07513,0)
const PEN_GRIP=Vector3(.01383,.08321,0)
var opposition:Quaternion
var palm:Skeleton3D
var controller
var left:bool
var holding:=false
var previous:=Vector2(-1,-1)
var rotations=[]

func setup(side):
	left=side=="left_hand"
	palm=load("res://assets/actors_runtime/shen-"+("left" if left else "right")+".scn").instantiate()
	add_child(palm)
	bind_joints()

func bind_joints():
	for i in range(1,16):
		var axis=Vector3.RIGHT if i<=3 else Vector3.BACK if left else Vector3.FORWARD
		var rest=palm.get_bone_global_rest(i)
		var angle=(Grip.THUMB if i<=3 else Grip.CURL)[(i-1)%3]
		rotations.append([palm.get_bone_rest(i).basis.get_rotation_quaternion(),(rest.basis.inverse()*axis).normalized(),deg_to_rad(angle)])
	var base=palm.get_bone_global_rest(1).basis.get_rotation_quaternion()
	var oppose=Quaternion(Vector3.BACK,deg_to_rad(38.35 if left else -38.45))*Quaternion(Vector3.UP,deg_to_rad(18.69 if left else -18.4))
	opposition=base.inverse()*oppose*base


func _ready():
	controller=get_parent()
	hold(false)

func hold(value:bool):
	holding=value
	var facing=Basis(Vector3.LEFT,Vector3.FORWARD,Vector3.DOWN)
	var sign_x=-1. if left else 1.
	facing=Basis(Vector3.UP,sign_x*.47)*Basis(Vector3.RIGHT,.24)*facing
	if holding and left:facing=Basis(Vector3.BACK,.17)*facing
	if holding and not left:
		var axis=(facing*PEN_AXIS).normalized()
		var target=Basis(Vector3.RIGHT,1.24)*Vector3.DOWN
		facing=Basis(target,-.38)*Basis(Quaternion(axis,target))*facing
	var grip=BELL_GRIP if left else PEN_GRIP
	var center=Vector3(-.024,-.019,0) if left else Vector3(.017,-.043,-.026)
	palm.transform=Transform3D(facing,center-facing*grip)
	# The source has relaxed, hanging forearms. Aim each sleeve back at its elbow.
	var forearm=Vector3(sign_x*.45,-.89,0).normalized()
	var elbow=Vector3(sign_x*.64,-.61,.46).normalized()
	if holding and not left:elbow=Vector3(.40,-.64,.66).normalized()
	palm.set_bone_pose_rotation(16,Quaternion(forearm,facing.inverse()*elbow))
	previous=Vector2(-1,-1)
	curl(Vector2.ONE if holding else Vector2(.21,.12))
	sleeve()

func sleeve():
	# The controller supplies the wrist. Only the far cloth follows the torso.
	var head=controller.get_parent().head
	var target=head.to_global(Vector3(-.29 if left else .29,-.53,.015))
	var local=palm.to_local(target)
	var cuff=palm.get_bone_pose_rotation(16)
	var axis=Vector3(-.45 if left else .45,-.89,0).normalized()
	var delta=(cuff.inverse()*local-axis*.39).limit_length(.37)
	delta+=axis*maxf(0.,-.07-delta.dot(axis))
	if palm.get_bone_pose_position(17).distance_squared_to(delta)>.000001:
		palm.set_bone_pose_position(17,delta)

func _process(_dt):
	if not visible:return
	sleeve()
	if holding:return
	curl(Vector2(.21+.79*controller.get_float("grip"),.12+.88*controller.get_float("trigger")))

func curl(amount:Vector2):
	if previous.distance_squared_to(amount)<.000025:return
	previous=amount
	for i in 15:
		var r=rotations[i]
		var bend=amount.y if i>=3 and i<6 else amount.x
		var angle=deg_to_rad((BELL if left else PEN)[i]) if holding else r[2]
		var rotation=Quaternion(r[1],angle*bend)
		if i==0:rotation=Quaternion.IDENTITY.slerp(opposition,bend)*rotation
		palm.set_bone_pose_rotation(i+1,r[0]*rotation)

func attach_tool(tool):
	var grip=BELL_GRIP if left else PEN_GRIP
	var up=-(palm.basis*(BELL_AXIS if left else PEN_AXIS)).normalized()
	var x=up.cross(Vector3.RIGHT).normalized()
	tool.transform=Transform3D(Basis(x,up,x.cross(up)),palm.transform*grip)
