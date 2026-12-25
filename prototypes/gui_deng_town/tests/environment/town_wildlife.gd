extends SceneTree
var failures:=0

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func _initialize():run.call_deferred()

func run():
	var t=load("res://scenes/main.tscn").instantiate()
	root.add_child(t)
	for i in 6:await physics_frame
	t.set_physics_process(false)
	var w=t.wildlife
	var kinds={}
	for h in w.habitats:
		kinds[h.species]=true
		check(h.size_factor<=1. and h.size_factor==w.SCALE[h.species],"habitat scale "+h.species)
		if h.species=="crow":check(h.size_factor*.598<.48,"crow bill to tail")
		if h.species=="rat":check(h.size_factor*.505<.31,"rat including tail")
		check(h.homes.size()==h.count,"population "+h.species)
	print("Habitats ",w.habitats.size()," species ",kinds.size())
	check(kinds.size()==12 and w.habitats.size()==19,"town habitats")
	t.cycle=1
	w.advance(.1)
	check(w.cat.behavior=="wait","return")
	t.cycle=2
	t.state.memory.previous={"seen":{11:1},"first":"letter","door":11}
	w.advance(.1)
	var home=t.dwellings.homes[11]
	var target=home.to_global(Vector3(home.entry,0,-2.25))
	check(w.cat.behavior=="guide" and w.cat.global_position.distance_to(target)<1.3,"guide")
	check(w.cat.actor.rig.get_child(0) is MeshInstance3D,"skinned cat")
	for cycle in [3,4]:
		t.cycle=cycle
		w.advance(.1)
		check(w.cat.behavior==("rest" if cycle==3 else "rub"),"inn behavior")
	w.events.begin("silence",w.habitats[9])
	w.reset()
	check(w.events.active=="" and w.events.bed.night_db==w.events.original_db,"reset")
	w.enabled=false
	w.advance(.1)
	check(not w.visible,"disabled")
	w.enabled=true
	w.advance(.1)
	check(w.visible,"enabled")
	t.queue_free()
	await process_frame
	OS.delay_msec(400)
	print("Town wildlife failures ",failures)
	quit(int(failures>0))
