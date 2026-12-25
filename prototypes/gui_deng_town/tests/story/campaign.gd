extends SceneTree
func _initialize():call_deferred("run")
func run():
	var t=load("res://scenes/systems/campaign.tscn").instantiate()
	root.add_child(t)
	for i in 12:await physics_frame
	assert(t.journal.text.contains("师父"))
	assert(t.survival.skills and t.player.allow_views)
	t.thread.restore([2,1,1,false])
	t.state.memory.passengers=true
	t.state.run.umbrella_found=true
	t.book.open(t,"thread")
	assert(t.book.pages[t.book.index].title=="长命缕")
	assert(t.book.pages.size()==4)
	t.book.close()
	t.clock.hour=17.51
	t.advance_time(1.)
	assert(t.clock.hour>17.51)
	t.clock.hour=22.
	t.set_apparitions_night(true)
	var h=t.dwellings.homes[9]
	t.player.reset_at(h.to_global(Vector3(h.entry,.1,-1.)))
	t.dwellings.advance(t)
	var a=t.survival.skills
	assert(a.ring(t) and not t.state.run.has("heard_drawer"))
	t.quiet_tick(.1)
	assert(t.discovery_reserved())
	a.advance(t,2.)
	assert(t.state.run.heard_drawer and t.survival.fires.count==3)
	var page=a.page
	page.open(false)
	page.change(2)
	var points=page.GLYPHS[2]
	page.start(points[0])
	for i in range(1,points.size()):page.sample(points[i])
	page.finish()
	assert(a.cast(t,2) and t.state.memory.prescription and not h.opened)
	page.close(true)
	t.queue_free()
	for i in 6:await process_frame
	OS.delay_msec(500)
	print("PASS questions, evidence, campaign clock")
	quit()
