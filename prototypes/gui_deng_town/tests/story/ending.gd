extends SceneTree
func _initialize():call_deferred("run")
func run():
	var t=load("res://scenes/systems/campaign.tscn").instantiate()
	root.add_child(t)
	for i in 12:await physics_frame
	t.ending.finish("names")
	assert(not t.state.permanent.has("keeper"))
	for key in t.witnesses.IDS:t.state.permanent[key]=true
	t.inner.return_to_gate(t)
	assert(not t.state.permanent.has("keeper"))
	for imprint in ["names","words"]:
		t.inner.armed=true
		t.inner.imprint=imprint
		t.inner.age=1.21
		t.inner.advance(t,.02)
		assert(t.state.permanent.keeper==imprint and t.ending.age==0.)
		t.inner.advance(t,2.)
		t.ending.advance(.01)
		assert(t.ending.beat==0)
		t.ending.advance(14.)
		assert(t.ending.age<0. and t.extra_pages().back().id=="keeper")
		await physics_frame
		var path="user://keeper-test.bin"
		assert(t.save_game(path)==OK)
		t.state.permanent.clear()
		assert(t.load_game(path) and t.state.permanent.keeper==imprint)
		assert(t.ending.age<0. and t.witnesses.pages().size()==3)
		DirAccess.remove_absolute(path)
	t.queue_free()
	for i in 6:await process_frame
	OS.delay_msec(500)
	print("PASS ending, incomplete evidence, ordinary reset, both imprints, save and resume")
	quit()
