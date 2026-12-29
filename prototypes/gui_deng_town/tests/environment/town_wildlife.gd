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
	check(kinds.size()==12 and w.habitats.size()==35,"town habitats")
	for i in [6,24,25,26,27,28,30,31,32,33]:check_encounter(w.habitats[i])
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

# Exercise actual town transforms and rig output, not just state labels.
func check_encounter(h):
	var kind=h.species
	h.hour=21. if kind in ["bat","firefly","moth"] else 14.
	h.rain=0.
	h.lit=true
	h.quiet=true
	h.respond("")
	h.reset_activity()
	var base=h.global_position
	if kind in ["moth","dragonfly","firefly"]:base.y-=1.5
	if kind=="spider":base.y-=1.97
	var far=base+Vector3.BACK*10.
	var close=base+Vector3.BACK*.56
	h.advance(.05,base+Vector3.BACK*(h.alert_radius+.38))
	check(h.root.visible and h.activity==h.Activity.WATCH,kind+" watch")
	for i in 126:h.advance(.05,close)
	var center:Vector3=h.motion.centers[0]
	print("Shelter ",kind," ",h.global_position," ",center)
	check(h.activity==h.Activity.SHELTER and is_equal_approx(h.alarm,1.),kind+" hold")
	match kind:
		"fish":check(center.y<-.12,"fish dive")
		"frog":check(h.to_global(center).y<-.94,"frog submerge")
		"snake":check(center.distance_to(h.route)<.15,"snake retreat")
		"bat":check(center.y>.62,"bat climb")
		"spider":check(center.y>-.08 and center.y<0.,"silk retract")
		"dragonfly":check(center.y>.06,"dragonfly lift")
		"moth":check(center.length()>.26,"moth scatter")
		"firefly":
			# Dummy rendering returns identity for multimesh transforms.
			var size=h.actor.glow_scale(h,h.elapsed,h.phases[0])
			check(size<.36,"firefly dim")
			if DisplayServer.get_name()!="headless":
				var light=h.parts.light.multimesh.get_instance_transform(0)
				check(is_equal_approx(light.basis.x.length(),h.size_factor*size),"firefly rig")
	for i in 160:h.advance(.05,far)
	check(h.activity==h.Activity.FORAGE and h.alarm==0.,kind+" resume")
	if kind=="moth":
		h.lit=false
		h.advance(.05,close)
		check(not h.root.visible,"dark lamp")
		h.lit=true
	if kind in ["moth","firefly","dragonfly","bat","snake"]:
		h.rain=1.
		h.advance(.05,close)
		check(not h.root.visible and h.activity==h.Activity.FORAGE,kind+" rain")
		h.rain=0.
	h.respond("freeze")
	h.startle()
	check(h.activity==h.Activity.FORAGE,kind+" story priority")
	h.respond("")
