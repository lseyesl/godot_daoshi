extends SceneTree
const Habitat=preload("habitat.gd")
var stage=Node3D.new()
var failures=0

func verify(ok:bool,key:String):
	print(key," ",ok)
	if not ok:failures+=1

func block(p:Vector3,size:Vector3):
	var body=StaticBody3D.new()
	var collision=CollisionShape3D.new()
	collision.shape=BoxShape3D.new()
	collision.shape.size=size
	body.position=p
	body.add_child(collision)
	stage.add_child(body)
	return body

func rat(pos:Vector3,goal:Vector3):
	var h=Habitat.new()
	h.automatic=false
	h.quiet=true
	h.hour=21.
	h.count=1
	h.radius=0.
	h.species="rat"
	h.position=pos
	h.food_points=PackedVector3Array([goal])
	stage.add_child(h)
	h.motion.agents[0].delay=0.
	return h

func _initialize():run.call_deferred()
func run():
	root.add_child(stage)
	block(Vector3(0,-.1,0),Vector3(4,.2,4))
	block(Vector3(0,.26,0),Vector3(.86,.52,.19))
	block(Vector3(4,-.1,0),Vector3(2,.2,2))
	block(Vector3(4,.04,.25),Vector3(2,.08,.5))
	block(Vector3(4,.08,.75),Vector3(2,.16,.5))
	block(Vector3(8,-.1,0),Vector3(2,.2,1.))
	block(Vector3(12,-.1,0),Vector3(4,.2,4))
	var hill=block(Vector3(16,-.1,0),Vector3(2,.2,2))
	hill.rotation.x=-.24
	var steep=block(Vector3(19,-.1,0),Vector3(2,.2,2))
	steep.rotation.x=-.86
	var climb=rat(Vector3(16,-.11,-.5),Vector3(0,.245,1.))
	var around=rat(Vector3(0,.009,-.66),Vector3(0,0,1.32))
	var steps=rat(Vector3(4,.009,-.42),Vector3(0,.16,1.18))
	var cliff=rat(Vector3(8,.009,0),Vector3(0,0,1.16))
	var left=rat(Vector3(12,.009,-.65),Vector3(0,0,1.3))
	var right=rat(Vector3(12,.009,.65),Vector3(0,0,1.3))
	right.rotation.y=PI
	for k in 3:await physics_frame
	var closest=INF
	var furthest=0.
	var side=0.
	var crossed=false
	var high=0.
	for k in 740:
		await physics_frame
		for h in [around,steps,cliff,left,right,climb]:h.advance(1./60.,h.global_position+Vector3.RIGHT*5.)
		var p=around.to_global(around.motion.centers[0])
		side=maxf(side,absf(p.x))
		if Vector2(maxf(0.,absf(p.x)-.43),maxf(0.,absf(p.z)-.095)).length()<.101:crossed=true
		closest=minf(closest,left.to_global(left.motion.centers[0]).distance_to(right.to_global(right.motion.centers[0])))
		furthest=maxf(furthest,cliff.motion.centers[0].z)
		high=maxf(high,steps.motion.centers[0].y)
	print("wall x ",side," end ",around.motion.centers[0]," solved ",around.motion.agents[0].terrain.solved)
	print("rise ",high," cliff extent ",furthest," gap ",closest," end ",left.motion.centers[0],right.motion.centers[0])
	verify(climb.motion.centers[0].y>.18 and climb.motion.meals>0,"incline")
	verify(climb.motion.Terrain.floor_at(climb,climb.to_local(Vector3(19,0,0)),.42,.42)==null,"steep grade")
	verify(not crossed and side>.53 and around.motion.meals>0 and around.motion.agents[0].terrain.solved>0,"A*")
	verify(high>.15 and steps.motion.meals>0,"steps")
	verify(furthest<=.501 and cliff.motion.meals==0,"cliff")
	verify(closest>.204 and left.motion.cross_yields>0 and left.motion.meals>0 and right.motion.meals>0,"different rotated habitats")
	verify(steps.motion.contacts>0,"animated paws")
	var sole=steps.motion.foot(steps,Transform3D(Basis.IDENTITY,Vector3(0,0,.63)),Vector3.ZERO)
	verify(absf(sole-.08)<.003,"8 cm paw correction")
	steps.limb_contacts=false
	verify(steps.motion.foot(steps,Transform3D.IDENTITY,Vector3.ZERO)==0.,"disabled contact")
	var reach=around.motion.reach(around,0,Vector3(0,.09,.38),Vector3(0,.09,.8),.012)
	verify(reach>.2 and reach<.5,"limb sweep")
	var before=left.motion.adjacent.size()
	right.hide()
	left.advance(.016,left.global_position+Vector3.RIGHT*5.)
	verify(left.motion.adjacent.size()==before-1,"hidden neighbor")
	stage.free()
	print("navigation failures ",failures)
	quit(int(failures>0))
