extends SceneTree
const Habitat=preload("habitat.gd")

func _initialize():run.call_deferred()

func run():
	var h=Habitat.new()
	h.automatic=false
	h.count=1
	h.quiet=true
	h.food_points=PackedVector3Array([Vector3(.42,0,0)])
	root.add_child(h)
	for kind in ["rat","cat","crow","sparrow","fish"]:
		h.species=kind
		h.hour=21. if kind=="rat" else 13.
		h.rebuild()
		for k in 420:h.advance(1./60.,Vector3.RIGHT*6.)
		assert(h.motion.meals==1 and h.motion.patches[0].cool>0.)
		for k in 720:h.advance(1./60.,Vector3.RIGHT*6.)
		assert(h.motion.meals>=2)
		h.rebuild()
		for k in 150:h.advance(1./60.,Vector3.RIGHT*6.)
		assert(h.motion.agents[0].goal==0)
		h.advance(.02,Vector3.ZERO)
		assert(h.motion.patches[0].owner==-1)
		h.motion.reset(h)
		assert(h.motion.meals==0)
		print(kind," consumption, cooldown, interruption, reset OK")
	h.advance(1./60.,Vector3.RIGHT*6.)
	h.respond("freeze")
	var pos=h.motion.agents[0].pos
	for k in 150:h.advance(.016,Vector3.RIGHT*6.)
	assert(h.motion.agents[0].pos==pos and h.motion.meals==0)
	h.free()
	print("PASS forage")
	quit()
