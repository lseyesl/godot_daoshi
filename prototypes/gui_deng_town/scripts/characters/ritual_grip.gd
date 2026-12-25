extends RefCounted
## GNM fingers already have independent skin weights. Express curls in the
## resting palm frame and cache each rotation axis in the joint's local frame.
const BODY="res://assets/actors_runtime/shen-zhao.scn"
const CURL=[81.,69.,46.]
const THUMB=[36.,43.,18.]
var groups:={}
var belt

func setup(v):
	if v.active.model_scene.resource_path!=BODY:return
	var rig:Skeleton3D=v.skeleton
	for side in ["left","right"]:
		var wrist=rig.get_bone_global_rest(v.socket_index(side+"_hand")).basis
		var joints=[]
		for digit in ["thumb","index","middle","ring","pinky"]:
			var axis=Vector3.RIGHT if digit=="thumb" else Vector3.BACK if side=="left" else Vector3.FORWARD
			for i in 3:
				var index=rig.find_bone("%s_hand_%s_%d"%[side,digit,i+1])
				if index<0:return
				var local=rig.get_bone_global_rest(index).basis.inverse()*wrist*axis
				var angle=THUMB[i] if digit=="thumb" else CURL[i]
				joints.append([index,local.normalized(),deg_to_rad(angle)])
		groups[side]=joints
	belt=v.skin.find_child("Bell",true,false)

func flex(rig,side:String,amount:float):
	if not groups.has(side):return
	for joint in groups[side]:
		var rest=rig.get_bone_rest(joint[0]).basis.get_rotation_quaternion()
		rig.set_bone_pose_rotation(joint[0],rest*Quaternion(joint[1],joint[2]*amount))
