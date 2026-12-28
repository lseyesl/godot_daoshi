extends SkeletonModifier3D
## Add a short, laboured breath over the current action. Use model axes,
## never the camera or the root. IK and the robe keep their original targets.
const Limbs=preload("res://addons/character_system/limbs.gd")
var visual
var bend:=[]
var arms:=[]
var age:=0.
var exertion:=0.

func setup(model):
	visual=model
	for role in ["Spine","Chest","Neck","Head"]:
		bend.append(model.bone(role))
	for side in ["Left","Right"]:
		arms.append([model.bone(side+"UpperArm"),model.bone(side+"LowerArm"),model.bone(side+"Hand")])
	active=false

func _process_modification():
	if not visual.is_visible_in_tree():return
	var s=get_skeleton()
	var ritual=s.get_node_or_null("RitualGesture")
	if ritual and ritual.active:return
	var axes=(s.global_basis.inverse()*visual.global_basis).orthonormalized()
	var breath=sin(age*3.8-.42*sin(age*3.8))
	var strength=exertion*(.63 if visual.current=="run" else 1.)
	var angles=[6.,7.+breath*1.9,5.,5.+1.6*breath]
	for i in bend.size():
		if bend[i]<0:continue
		var down=axes.z.rotated(axes.x,deg_to_rad(angles[i]))
		Limbs.aim(s,bend[i],axes.z,down,strength)
	if visual.current!="idle":return
	# Let the hands hang in front of the sash instead of sticking out at
	# the sides of the frozen rest clip. Keep one elbow slightly tighter.
	for i in arms.size():
		var chain=arms[i]
		if chain.has(-1):continue
		var sign_x=1. if i==0 else -1.
		for j in 2:
			var segment=s.get_bone_global_pose(chain[j+1]).origin-s.get_bone_global_pose(chain[j]).origin
			var target=Vector3(sign_x*.19,-1.,.14) if j==0 else Vector3(-sign_x*.18,-1.,.47 if i==0 else .25)
			Limbs.aim(s,chain[j],segment,axes*target,strength*.84)
