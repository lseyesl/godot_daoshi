extends SceneTree
const Habitat=preload("habitat.gd")
func _initialize():run.call_deferred()
func run():
	var h=Habitat.new()
	h.automatic=false
	root.add_child(h)
	var manual=Node.new()
	h.add_child(manual)
	manual.owner=h
	var positions=h.homes.duplicate()
	h.rebuild()
	assert(h.homes==positions and h.get_child_count()==1 and h.get_child_count(true)==2)
	var scene=PackedScene.new()
	assert(scene.pack(h)==OK and ResourceSaver.save(scene,"user://habitat.tscn")==OK)
	var copy=load("user://habitat.tscn").instantiate()
	root.add_child(copy)
	assert(copy.get_child_count()==1 and copy.homes==positions)
	copy.free()
	h.species="crow"
	h.rebuild()
	for dist in [20,55,105,7]:
		h.advance(.3,Vector3.RIGHT*dist)
		assert(h.detail==[1,2,3,0][[20,55,105,7].find(dist)])
	h.advance(.1,Vector3.ZERO)
	assert(h.speaker.playing)
	h.quiet=true
	h.advance(.1,Vector3.ZERO)
	assert(not h.speaker.playing)
	h.species="moth"
	h.rebuild()
	h.hour=23.
	assert(h.active_now())
	h.rain=1.
	assert(not h.active_now())
	h.rain=0.
	h.lit=false
	assert(not h.active_now())
	h.showcase=true
	# CHECKS
	h.species="cat"
	h.rebuild()
	assert(h.actor.rig.get_bone_count()==24)
	for mode in ["","wait","rest","rub","guide"]:
		h.behavior=mode
		for i in 60:h.advance(.02,Vector3.ZERO)
		assert(h.actor.rig.get_bone_global_pose(6).is_finite())
	assert(h.actor.offset>0.)
	for kind in ["frog","fish","bat","dragonfly","spider","snake"]:
		h.species=kind
		h.rebuild()
		h.advance(.1,Vector3.ZERO)
		h.advance(.3,Vector3.ZERO)
		assert(h.actor and h.parts.body.multimesh.get_instance_transform(0).is_finite())
		if kind=="frog":assert(h.parts.body.multimesh.get_instance_transform(0).origin.y>.25)
	for kind in ["rat","moth","firefly"]:
		h.species=kind
		h.rebuild()
		h.advance(.1,Vector3.ZERO)
		h.advance(.9,Vector3.ZERO)
		assert(h.actor and h.parts.body.multimesh.instance_count==3)
		if kind=="rat":assert(h.parts.body.multimesh.get_instance_transform(0).origin.z>1.8)
	for kind in ["crow","sparrow"]:
		h.species=kind
		h.rebuild()
		h.advance(.1,Vector3.ZERO)
		h.advance(1.,Vector3.ZERO)
		assert(h.parts.body.multimesh.get_instance_transform(0).origin.y>1.)
		h.advance(5.,Vector3.ZERO)
		assert(h.parts.body.multimesh.get_instance_transform(0).origin.y<.22)
	h.free()
	print("PASS wildlife")
	quit()
