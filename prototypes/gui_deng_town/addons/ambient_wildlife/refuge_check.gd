extends SceneTree
## Approach from both sides, then pursue the animal to its new shelter.
const Habitat=preload("habitat.gd")
var failures:=0

func check(ok:bool,label:String):
	if not ok:
		failures+=1
		push_error(label)

func _initialize():
	run.call_deferred()

func sample(kind:String):
	var h=Habitat.new()
	h.automatic=false
	h.cautious=true
	h.species=kind
	h.hour=21. if kind=="rat" else 12.
	h.alert_radius=Habitat.INSTINCTS[kind][0]
	h.quiet=true
	h.count=1
	h.route=Vector3.RIGHT*1.65
	h.obstacle_mask=0
	root.add_child(h)
	return h

func pass_flock(kind:String,speed:float,side:Vector3):
	var h=sample(kind)
	h.count=8 if kind=="sparrow" else 4
	h.radius=.95
	h.route=side*2.7 # deliberately put the authored route towards the player
	h.rebuild()
	var closest:=INF
	var crossed:=false
	var flying:=false
	for frame in int(15.*60./speed):
		var observer:=side*(7.5-frame*speed/60.)
		h.advance(1./60.,observer)
		for pos in h.motion.centers:
			var head:=observer+Vector3.UP*1.6
			closest=minf(closest,head.distance_to(pos+Vector3.UP*.13))
			if pos.y>1.:flying=true
			if pos.y<.3 and pos.distance_to(observer)<.55:crossed=true
	print(kind," speed ",speed," clearance ",closest)
	check(flying and closest>1. and not crossed,kind+" passed too close")
	h.free()

func pursue(kind:String):
	var h=sample(kind)
	for frame in 110:h.advance(.05,Vector3.BACK)
	var hidden:Vector3=h.motion.centers[0]
	check(h.activity==h.Activity.SHELTER,kind+" failed to stay hidden")
	var observer:=hidden+Vector3.BACK*.5
	h.advance(.05,observer)
	check(h.activity==h.Activity.FLEE,kind+" ignored approach to cover")
	check(hidden.distance_to(h.motion.centers[0])<.3,kind+" snapped on departure")
	for frame in 110:h.advance(.05,observer)
	check(observer.distance_to(h.motion.centers[0])>1.,kind+" failed to evade")
	for frame in 180:h.advance(.05,Vector3.BACK*10.)
	check(h.activity==h.Activity.FORAGE and h.refuge.targets.is_empty(),kind+" failed to return")
	h.free()

func run():
	for kind in ["crow","sparrow"]:
		for speed in [1.05,4.5]:
			for side in [Vector3.BACK,Vector3.FORWARD,Vector3.RIGHT]:
				pass_flock(kind,speed,side)
	for kind in ["crow","sparrow","rat","snake","cat"]:
		pursue(kind)
	print("Refuge failures ",failures)
	quit(int(failures>0))
