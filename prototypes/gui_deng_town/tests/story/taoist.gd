extends SceneTree
var failures:=0
func check(ok,label):
	if not ok:
		failures+=1
		push_error(label)
func _initialize():call_deferred("run")
func trace(page,k):
	page.open(false)
	page.change(k-page.kind)
	var path=page.GLYPHS[k]
	page.start(path[0])
	for i in range(1,path.size()):page.sample(path[i])
	page.finish()
	check(page.complete,"trace "+str(k))

func run():
	var t=load("res://scenes/main.tscn").instantiate()
	root.add_child(t)
	for i in 10:await physics_frame
	var s=t.survival
	var a=s.skills
	var before=t.facts()
	t.clock.hour=12.
	t.set_apparitions_night(false)
	check(a.ring(t) and a.delay>0. and not a.ring(t),"day and cooldown")
	a.clear()
	t.clock.hour=21.
	t.set_apparitions_night(true)
	var visited=0
	for ghost in t.apparitions.get_children():
		if not a.TRACES.has(ghost.get_meta("actor_id","")):continue
		t.player.reset_at(ghost.global_position+Vector3.UP*.4)
		check(a.listen(t)==ghost,"hidden "+ghost.name)
		ghost.seen=true
		check(a.listen(t)==ghost and not ghost.figure.visible,"residual "+ghost.name)
		ghost.seen=false
		visited+=1
	check(visited==5,"sighting coverage")
	t.player.reset_at(Vector3(2,.04,-21))
	check(a.ring(t) and a.delay>0.,"ghost reply "+s.message)
	check(not a.notice.contains("方"),"no direction before echo")
	a.advance(t,1.)
	check(a.notice.contains("方"),"direction with reply")
	a.advance(t,1.1)
	s.room.offered=true
	t.player.set_first_person(true)
	check(a.available(t),"passive invitation in first person")
	t.player.set_first_person(false)
	check(a.available(t),"passive invitation in third person")
	s.room.offered=false
	check(a.ring(t) and a.follows>0.,"repeat")
	s.advance(t,.1)
	if s.shadow.actor and s.shadow.actor.visible:check(a.nearest(t,22.)!=null,"shadow")
	check(s.fires.count==3 and t.facts()==before and not t.exploration.rite.active(),"isolated bell")
	t.exploration.focus="ledger"
	a.advance(t,3.)
	check(not a.ring(t),"story priority")
	t.exploration.focus=""
	t.on_phase_changed(false)
	check(a.follows==0. and a.delay==0.,"morning reset")
	var page=a.page
	t.clock.hour=9.
	trace(page,0)
	check(not a.cast(t,0) and paused,"daylight practice")
	page.close()
	t.clock.hour=22.
	t.on_phase_changed(true)
	page.open(false)
	var first=page.GLYPHS[0]
	page.start(first[0])
	page.sample(first[-1])
	page.finish()
	check(not page.complete and not a.cast(t,0),"shortcut")
	page.close()
	check(not paused and s.fires.count==3,"cancel")
	trace(page,1)
	check(a.cast(t,1) and not a.cast(t,1) and a.nearest(t,22.)==null,"hush once")
	check(a.effects.pulse!=null,"visible release")
	page.close()
	check(s.fires.count==2 and s.fires.charm,"independent fire")
	a.advance(t,37.)
	check(not a.protects(t),"expires")
	trace(page,2)
	check(not a.cast(t,2) and s.fires.count==2,"no doorstep")
	page.close()
	var home=t.dwellings.homes[9]
	t.player.reset_at(home.to_global(Vector3(home.entry,.1,-1.)))
	t.dwellings.advance(t)
	var opened=home.opened
	trace(page,2)
	check(a.cast(t,2) and a.protects(t) and home.opened==opened,"door")
	check(a.effects.seal!=null and a.effects.seal.get_child_count()==page.GLYPHS[2].size(),"posted seal")
	page.close()
	t.player.reset_at(t.player.spawn)
	check(not a.protects(t),"outside perimeter")
	trace(page,0)
	check(not a.cast(t,0) and s.fires.count==1,"last ember")
	page.close()
	var path="user://taoist-check.bin"
	check(t.save_game(path)==OK and t.load_game(path) and s.fires.count==1 and a.timers[2]==0.,"save charge")
	check(a.effects.seal==null,"clean seal")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	s.fires.cleanse()
	s.fires.cancel(false)
	check(s.fires.answer("keeper",true,2.,true),"loan")
	trace(page,0)
	check(a.cast(t,0) and s.fires.count==1 and s.fires.loans==["keeper"],"borrowed fire")
	page.close()
	s.fires.recall()
	check(s.fires.count==2 and a.protects(t),"recall")
	t.inner.return_to_gate(t)
	check(not a.protects(t) and s.fires.count==3,"cycle")
	for i in 12:await physics_frame
	print("Taoist failures ",failures)
	t.queue_free()
	for i in 4:await process_frame
	OS.delay_msec(650)
	quit(int(failures>0))
