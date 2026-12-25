extends "res://tests/story/umbrella.gd"
## Isolate the two cases that used to lock the paper out.
func run():
	t=preload("res://scenes/one_night.tscn").instantiate()
	root.add_child(t)
	for i in 6:await physics_frame
	t.set_physics_process(false)
	t.player.playback_enabled=false
	u=t.umbrella
	use(INN,"take")
	use(INN,"return")
	check(not t.echo_caption.text.contains("身后"),"no phantom before dusk")
	use(INN,"take")
	use(TREE,"dusk")
	tick(42)
	for i in 4:
		t.player.velocity=Vector3.FORWARD*2.
		tick(5)
		t.player.velocity=Vector3.ZERO
		tick(10)
		check(u.encounters==i+1,"completed stop")
		var offset=u.props.shadow.global_position.z-t.player.global_position.z
		match i:
			0:check(offset>1. and t.echo_caption.text.contains("两步"),"first pair")
			1:check(offset<1. and offset>0. and not t.echo_caption.text.contains("两步"),"closer")
			2:check(absf(u.props.shadow.rotation.y)>1.,"sideways")
			3:check(offset<0.,"ahead")
		tick(30)
	t.player.position=SHOP
	tick(2)
	check(t.candidate().hint.contains("听") and not t.candidate().hint.contains("回应"),"listen first")
	var path="user://paper-%d.save"%OS.get_process_id()
	check(t.save_game(path)==OK,"checkpoint without reading")
	await tap(KEY_J)
	check(paused and u.read_page() and t.book.pages[t.book.index].id=="umbrella_paper","night reading")
	await tap(KEY_J)
	check(t.load_game(path) and not u.read_page(),"skip paper")
	reply()
	check(not u.read_page(),"intuition allowed")
	tick(45)
	check(t.echo_caption.text.contains("那便好") and not t.request_interaction("umbrella/paper"),"let farewell finish")
	tick(7)
	check(t.choose_target()=="umbrella/paper","paper after sending")
	t.inner.return_to_gate(t)
	tick(2)
	use(SHOP,"paper")
	await tap(JOY_BUTTON_Y,true)
	check(paused and u.done() and u.read_page() and t.book.pages[t.book.index].id=="umbrella_paper","next cycle reread")
	await tap(JOY_BUTTON_Y,true)
	check(not t.request_interaction("umbrella/leave"),"no replay")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	t.queue_free()
	await process_frame
	OS.delay_msec(350)
	print("Umbrella revisit failures ",failures)
	quit(int(failures>0))
