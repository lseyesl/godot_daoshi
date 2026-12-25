extends SceneTree
var t
var w
func _initialize():call_deferred("run")
func at(p,yaw=0.):
	t.player.reset_at(p)
	t.player.orbit_yaw=yaw
	t.player.orbit_pitch=-.08
	t.player.update_camera()
	t.dwellings.advance(t)
func use(id):
	print(id," ",t.candidate().hint)
	if not t.request_interaction("witness/"+id):
		push_error("blocked "+id+" by "+t.choose_target())
		quit(1)
func run():
	t=load("res://scenes/systems/campaign.tscn").instantiate()
	root.add_child(t)
	for i in 12:await physics_frame
	w=t.witnesses
	at(w.DOCK)
	use("draft")
	for s in [-1,1]:
		at(w.DOCK+Vector3(.38,0,2.36*s))
		w.advance(.1)
		assert(not t.request_interaction("witness/key"))
		w.advance(.72)
		use("key")
	assert(not t.request_interaction("witness/shore"))
	t.exploration.rite.stage=t.exploration.rite.Stage.TAKEN
	use("shore")
	at(w.SHOP,.71)
	use("paper")
	use("read")
	assert(not t.request_interaction("witness/read"))
	at(w.SHOP,-.71)
	use("read")
	use("join")
	t.clock.hour=22.
	at(w.COURT,PI/2.)
	use("bow")
	w.advance(.1)
	assert(not w.walking)
	at(w.COURT,-PI/2.)
	use("bow")
	at(w.COURT+Vector3.RIGHT*4,-PI/2.)
	w.advance(.1)
	assert(w.step("bow")==1)
	at(t.inner.WEST-Vector3.UP)
	t.inner.armed=true
	w.advance(.1)
	assert(t.state.permanent.has_all(w.IDS))
	assert(w.pages().size()==3)
	t.queue_free()
	for i in 6:await process_frame
	OS.delay_msec(500)
	print("PASS dock, paper, courtyard, failed attempts and retry")
	quit()
