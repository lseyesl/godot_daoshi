extends SkeletonModifier3D
## Upper-body performance, evaluated after locomotion and foot planting.
const Limbs=preload("res://addons/character_system/limbs.gd")
const RISE=.27
const WRIST=Vector3(.227,1.268,.367)
const GRIP=Vector3(.030,.090,0)
# Measured palm-space clearances for the curled hand mesh.
const BELL_GRIP=Vector3(-.017,.076,0)
const PEN_GRIP=Vector3(.016,.081,0)
const BELL_AXIS=Vector3(.15,.45,1.)
const PEN_AXIS=Vector3(-.05,.45,1.)
var bell_grip:=Vector3.ZERO
var fingers=preload("ritual_grip.gd").new()
var visual
var page
var bell:Node3D
var tongue:Node3D
const PAPER_SIZE:=Vector3(.165,.317,.002)
const PAPER_SCALE:=.72
var paper:Node3D
var brush:Node3D
var strokes=ImmediateMesh.new()
var red:StandardMaterial3D
var phase:=""
var elapsed:=0.
var weight:=0.
var point:=Vector2.ZERO
var release:=0.
var sealed:=false
var pen_tip:=Vector3.ZERO
var ink_point:=Vector3.ZERO
var right_grip:=Vector3.ZERO
var last_size:=-1
var last_kind:=-1
var updates:=0
var span:=1.

func setup(model,sheet):
	visual=model
	page=sheet
	name="RitualGesture"
	process_mode=Node.PROCESS_MODE_ALWAYS
	var s=visual.skeleton
	for side in ["Left","Right"]:
		for role in ["UpperArm","LowerArm","Hand"]:
			if model.bone(side+role)<0:return
	fingers.setup(model)
	span=model.to_local(s.to_global(s.get_bone_global_rest(model.bone("RightUpperArm")).origin)).y/1.412
	var props=preload("ritual_props.gd").new()
	props.build(self,self)
	bell=props.bell
	tongue=props.tongue
	brush=props.brush
	red=props.red
	paper=Node3D.new()
	add_child(paper)
	var card=BoxMesh.new()
	card.size=PAPER_SIZE
	props.piece(paper,card,props.paint("f3c566"))
	red.emission_enabled=true
	red.emission=Color("7d160e")
	red.cull_mode=BaseMaterial3D.CULL_DISABLED
	props.piece(paper,strokes,red)
	stop()

func stop():
	phase=""
	weight=0.
	if not bell:return
	if fingers.belt:fingers.belt.show()
	for part in [bell,brush,paper]:part.hide()
	set_process(false)
	active=false

func begin(action):
	if not bell:return
	phase=action
	elapsed=0.
	release=0.
	weight=0.
	sealed=false
	last_size=-1
	bell.hide()
	if fingers.belt:fingers.belt.show()
	brush.visible=action=="draw"
	paper.visible=action=="draw"
	active=true
	set_process(true)

func finish(success:bool):
	if phase!="draw":return
	phase="release"
	sealed=success
	elapsed=0.

func _process(dt):
	if get_tree().paused and not page.visible:return
	elapsed+=dt
	match phase:
		"bell":
			weight=smoothstep(0.,.16,elapsed)*(1.-smoothstep(.99,1.16,elapsed))
			if elapsed>=1.16:stop()
		"draw":
			weight=smoothstep(0.,RISE,elapsed)
			point=page.pen if page.writing else page.trail[-1] if page.complete else page.GLYPHS[page.kind][0]
			if page.kind!=last_kind or page.trail.size()!=last_size:trace()
			# The sheet pauses the town, including the ordinary skeleton callback.
			if get_tree().paused:visual.skeleton.advance(dt)
		"release":
			release=smoothstep(0.,.25,elapsed) if sealed else 0.
			var hold=.63 if sealed else 0.
			weight=minf(weight,1.-smoothstep(hold,hold+.29,elapsed))
			if elapsed>hold+.29:stop()

func uv(p:Vector2)->Vector3:
	return Vector3(-clampf(p.x,-90.,90.),-clampf(p.y,-190.,190.),0)*.00079

func trace():
	strokes.clear_surfaces()
	last_size=page.trail.size()
	last_kind=page.kind
	if last_size<2:return
	strokes.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,last_size):
		var a=uv(page.trail[i-1])
		var b=uv(page.trail[i])
		var edge=(b-a).cross(Vector3.BACK).normalized()*.004
		for face in [-.0015,.0015]:
			for v in [a-edge,a+edge,b+edge,a-edge,b+edge,b-edge]:
				strokes.surface_add_vertex(v+Vector3.BACK*face)
	strokes.surface_end()

func frame_for(direction:Vector3)->Basis:
	var y=direction.normalized()
	var x=y.cross(Vector3.DOWN).normalized()
	return Basis(x,y,x.cross(y))

func hand(side:String,target:Vector3,direction:Vector3)->Transform3D:
	var s=visual.skeleton
	var sign_x=-1. if side=="Right" else 1.
	var tip=visual.socket_index(side.to_lower()+"_hand")
	var parent=visual.bone(side+"LowerArm")
	var frame=s.global_basis.inverse()*visual.global_basis
	var pole=frame*Vector3(sign_x*.72,-1.,-.35)
	Limbs.solve(s,visual.bone(side+"UpperArm"),parent,tip,visual.to_global(target*span),pole,weight)
	var basis=frame_for(direction)
	var local=s.get_bone_global_pose(s.get_bone_parent(tip)).basis.inverse()*frame*basis
	s.set_bone_pose_rotation(tip,s.get_bone_pose_rotation(tip).slerp(local.orthonormalized().get_rotation_quaternion(),weight))
	return visual.global_transform.affine_inverse()*visual.socket_transform(side.to_lower()+"_hand")

func _process_modification():
	if weight<=0. or not bell:return
	updates+=1
	var scale_by=span*maxf(.001,smoothstep(.1,.85,weight))
	if phase=="bell":
		var raised=smoothstep(.16,.36,elapsed)*(1.-smoothstep(.78,.99,elapsed))
		var time=maxf(0.,elapsed-.34)
		var shake=sin(time*TAU*3.25)*exp(-time*2.8)*raised
		var direction=Vector3(-.86,-.41,.44).lerp(Vector3(-.12,.43+shake*.72,1.),raised)
		var grip=Vector3(.185,.997,.089).lerp(Vector3(.286,1.41+.052*shake,.412),raised)
		grip.z+=.075*sin(raised*PI)
		var pose=hand("Left",grip-frame_for(direction)*BELL_GRIP,direction)
		fingers.flex(visual.skeleton,"left",weight)
		bell.visible=elapsed>=.16 and elapsed<=.99
		if fingers.belt:fingers.belt.visible=not bell.visible
		bell_grip=pose*(BELL_GRIP*span)
		var up=pose.basis*(-BELL_AXIS.normalized())
		var axis=up.cross(Vector3.BACK).normalized()
		bell.global_transform=visual.global_transform*Transform3D(Basis(axis,up,axis.cross(up)).scaled(Vector3.ONE*span),bell_grip)
		tongue.rotation.x=.49*sin(time*TAU*3.25-1.)*exp(-time*2.8)*raised
		return
	fingers.flex(visual.skeleton,"right",weight)
	fingers.flex(visual.skeleton,"left",weight*.76)
	var head=visual.bone("Head")
	if head>=0:
		var axes=visual.skeleton.global_basis.inverse()*visual.global_basis
		Limbs.aim(visual.skeleton,head,axes.z,axes*Vector3(.11,-.36,1),weight)
	var left=hand("Left",WRIST+Vector3(-.044,.073,.055)*release,Vector3(-.58,.25,1))
	# Keep the edge pinched at the same depth; only the sheet and ink shrink.
	var sheet_scale=scale_by*PAPER_SCALE
	var pinch=left*(Vector3(-GRIP.x,GRIP.y,0)*span)
	var paper_center=pinch-Vector3(PAPER_SIZE.x*.5*PAPER_SCALE-.0095,-.016,0)*scale_by
	paper.global_transform=visual.global_transform*Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*sheet_scale),paper_center)
	ink_point=paper_center+uv(point)*sheet_scale
	var axis=Vector3(.64,.08,1.).normalized()
	var nib=frame_for(axis)*PEN_AXIS.normalized()
	var offset=frame_for(axis)*PEN_GRIP
	var wrist=ink_point/span-nib*.165-offset+Vector3(-.165,-.098,-.064)*release
	# While the paper is still lifting, approach it from outside the robe.
	if phase=="draw" or phase=="release":
		wrist=wrist.lerp(Vector3(-.235,1.16,.36),1.-smoothstep(.58,.98,weight))
	var pose=hand("Right",wrist,axis)
	right_grip=pose*(PEN_GRIP*span)
	nib=pose.basis*PEN_AXIS.normalized()
	var y=-nib
	var x=y.cross(Vector3.DOWN).normalized()
	brush.global_transform=visual.global_transform*Transform3D(Basis(x,y,x.cross(y)).scaled(Vector3.ONE*scale_by),right_grip)
	pen_tip=right_grip+nib*.165*scale_by
