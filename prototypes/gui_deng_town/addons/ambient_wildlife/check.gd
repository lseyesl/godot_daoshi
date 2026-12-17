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
	# CHECKS
	h.free()
	print("PASS wildlife")
	quit()
