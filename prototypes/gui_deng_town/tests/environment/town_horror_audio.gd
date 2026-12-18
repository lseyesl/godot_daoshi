extends SceneTree
func _initialize():call_deferred("run")
func run():
	var town=preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 10:await physics_frame
	town.set_physics_process(false)
	var h=town.horror_audio
	var s=h.sound
	var p=town.player
	var pos=Vector3(-13.,.65,3.)
	p.reset_at(pos)
	town.arrived=true
	town.clock.hour=21.
	town.set_apparitions_night(true)
	assert(h.location(town,Vector3(-2.9,.01,-8.45))=="house")
	assert(h.location(town,Vector3(14,0,-23))=="bank")
	var f=Vector3.FORWARD
	h.day=false
	h.place="street"
	h.since=5.
	h.walked=4.
	h.stopped=1.
	h.choose(town,pos,f,Vector3.RIGHT,3)
	assert(s.active=="snap" and s.follow=="bare")
	town.exploration.focus="ledger"
	h.advance(town,.2)
	assert(s.active=="" and h.reserved(town))
	town.exploration.focus=""
	h.reset(town)
	h.since=8.
	h.place="house"
	h.choose(town,pos,f,Vector3.RIGHT,3)
	assert(s.active=="above")
	s.reset()
	h.place="street"
	h.choose(town,pos,f,Vector3.RIGHT,1)
	assert(s.active=="breath")
	s.reset()
	town.cycle=1
	h.choose(town,pos,f,Vector3.LEFT,1)
	assert(s.pitch<1. and s.origin.x>pos.x)
	s.reset()
	h.day=true
	h.since=15.
	h.choose(town,pos,f,Vector3.RIGHT,1)
	assert(s.active=="cloth")
	s.reset()
	h.storm=.3
	h.choose(town,pos,f,Vector3.RIGHT,3)
	assert(s.active=="thunder")
	town.exploration.reset(town)
	assert(s.active=="" and s.hush==0. and s.history.is_empty())
	assert(town.survival.fires.count==3 and town.found.is_empty())
	town.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("PASS town priorities, location, day, low fire, return, storm and reset")
	quit()
