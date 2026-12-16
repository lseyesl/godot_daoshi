extends "res://tests/story/one_night.gd"
## Isolated checkpoints. The companion umbrella_walk test uses the real controller.
var t
var u
const INN=Vector3(1.55,.02,-6.8)
const TREE=Vector3(-6.,.45,6.)
const SHOP=Vector3(-5.65,-.07,1.95)
const HOOK=Vector3(3.7,.14,-22.6)

func tick(count:int):
	for i in count:
		t.advance_time(.1)
		t.exploration.advance(t,.1)

func use(at:Vector3,id:String):
	t.player.position=at
	check(t.request_interaction("umbrella/"+id),id+" got "+t.choose_target())

func reply():
	t.player.position=SHOP
	tick(18)
	check(u.beat==u.Beat.LISTEN,"double knock")
	use(SHOP,"tap")
	tick(10)
	check(u.revealed(),"revealed")
	check(not t.request_interaction("umbrella/leave"),"allow time to read")
	tick(38)
	use(SHOP,"leave")
	check(u.done() and not u.held() and not t.request_interaction("umbrella/leave"),"send once")

func run():
	t=preload("res://scenes/one_night.tscn").instantiate()
	root.add_child(t)
	await process_frame
	for i in 5:await physics_frame
	t.set_physics_process(false)
	t.player.playback_enabled=false
	u=t.umbrella
	var path="user://umbrella-%d.save"%OS.get_process_id()
	t.interact("ledger")
	use(INN,"take")
	use(SHOP,"paper")
	await tap(JOY_BUTTON_Y,true)
	check(paused and t.book.pages[t.book.index].id=="umbrella_paper","pad reads paper")
	await tap(JOY_BUTTON_Y,true)
	check(not paused,"close paper")
	use(TREE,"dusk")
	tick(42)
	check(not t.encounter.active and t.clock.is_night(),"independent dusk")
	use(SHOP,"tap")
	tick(50)
	check(not u.revealed() and u.beat==u.Beat.LISTEN,"early tap retries")
	check(t.save_game(path)==OK,"save interrupted")
	t.clock.hour=5.999
	tick(3)
	check(not t.clock.is_night() and not u.props.shadow.visible and u.held(),"dawn")
	t.inner.return_to_gate(t)
	tick(2)
	check(not u.held() and u.read_page() and not u.done(),"unresolved return")
	check(t.load_game(path) and u.held() and u.beat==u.Beat.IDLE and t.found.has("ledger"),"resume")
	t.interact("letter")
	t.interact("old_lantern")
	check(t.quest.ready(t.found) and not t.pending_exchange,"gather at night")
	check(t.journal.text.contains("唤掌柜"),"journal matches the night action")
	reply()
	t.player.position=HOOK
	t.player.camera.global_position=Vector3(3.7,1.5,-21.)
	t.player.camera.look_at(Vector3(3.7,1.5,-24.))
	check(t.request_interaction("dusk") and t.encounter.active,"resume keeper")
	tick(330)
	check(not t.journal.text.contains("唤掌柜"),"retire greeting prompt")
	check(t.request_interaction("hook"),"hang after farewell")
	t.exploration.rite.turn(true)
	check(t.request_interaction("ring"),"ring after farewell")
	tick(75)
	check(t.exploration.rite.released(),"both stories")
	t.inner.return_to_gate(t)
	tick(2)
	t.player.position=INN
	check(u.done() and u.props.carving.visible and not t.request_interaction("umbrella/take"),"permanent farewell")
	t.book.open(t,"umbrella_paper")
	check(t.book.pages[t.book.index].id=="umbrella_paper","paper survives return")
	t.book.close()
	check(t.load_game(path),"alternate order")
	t.interact("letter")
	t.interact("old_lantern")
	t.player.position=HOOK
	t.player.camera.global_position=Vector3(3.7,1.5,-21.)
	t.player.camera.look_at(Vector3(3.7,1.5,-24.))
	check(t.request_interaction("dusk"),"resume first")
	t.player.position=SHOP
	check(not t.request_interaction("umbrella/tap") and u.note().contains("安静"),"keeper owns stage")
	t.player.position=HOOK
	t.player.camera.global_position=Vector3(3.7,1.5,-21.)
	t.player.camera.look_at(Vector3(3.7,1.5,-24.))
	tick(330)
	check(t.request_interaction("hook"),"hang first")
	t.exploration.rite.turn(true)
	check(t.request_interaction("ring"),"ring first")
	tick(75)
	reply()
	check(t.exploration.rite.released() and t.exploration.rite.token.visible,"token retained")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	t.queue_free()
	await process_frame
	OS.delay_msec(350)
	print("Umbrella crossover failures ",failures)
	quit(int(failures>0))
