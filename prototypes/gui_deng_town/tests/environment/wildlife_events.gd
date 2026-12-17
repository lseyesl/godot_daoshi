extends SceneTree
func _initialize():run.call_deferred()
func run():
	var h=preload("res://addons/ambient_wildlife/habitat.gd").new()
	h.automatic=false
	h.hour=23.
	root.add_child(h)
	var e=preload("res://scripts/runtime/wildlife_events.gd").new()
	var lamp=OmniLight3D.new()
	root.add_child(lamp)
	h.set_meta("lamp",lamp)
	e.bed=preload("res://addons/ambient_audio/zone.gd").new()
	e.original_db=-18.
	for pair in [["crow","watch"],["crow","reverse"],["rat","scatter"],["moth","linger"],["fish","freeze"],["cat","stare"],["frog","silence"]]:
		h.species=pair[0]
		h.rebuild()
		e.reset()
		e.dark=true
		e.advance(10.,true,0. if pair[1]=="reverse" else 22.,false,Vector3.RIGHT*5.,[h])
		assert(e.active==pair[1])
		h.advance(.4,Vector3.RIGHT*5.)
		if e.active=="freeze":assert(h.elapsed==0.)
		if e.active=="silence":assert(e.bed.night_db==-80.)
		if e.active=="linger":assert(not lamp.visible)
		e.advance(.1,true,22.,true,Vector3.ZERO,[h])
		assert(e.active=="" and h.reaction=="" and lamp.visible and e.bed.night_db==-18.)
	var home=Node3D.new()
	root.add_child(home)
	home.set_meta("entry",0.)
	var game={"cycle":1,"passage":preload("res://scripts/episodes/prologue/return_memory.gd").new(),"state":{"memory":{}},"regions":{"inn":{"anchor":home}}}
	assert(e.cat_plan(game).mode=="wait")
	game.cycle=2
	assert(e.cat_plan(game).mode=="wait")
	game.cycle=3
	assert(e.cat_plan(game).mode=="rest")
	home.free()
	e.bed.free()
	h.free()
	lamp.free()
	print("PASS seven optional anomalies and interruption")
	quit()
