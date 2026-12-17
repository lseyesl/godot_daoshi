extends SceneTree
## Checkpoints for optional traces. The continuous route is covered by story_walk.
var t
var h
var failures:=0
var folder:=""
var file="user://previous-%d.bin"%OS.get_process_id()
const State=preload("res://addons/story_runtime/state.gd")
func _initialize():run.call_deferred()

func check(ok:bool,msg:String):
	if not ok:
		failures+=1
		push_error(msg)

func place(pos:Vector3,eye:Vector3,aim:Vector3):
	t.player.position=h.to_global(pos)
	t.dwellings.advance(t)
	t.player.camera.global_position=h.to_global(eye)
	t.player.camera.look_at(h.to_global(aim))

func snap(id:String):
	if folder.is_empty():return
	t.update_hillside_lighting()
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(id+".png"))==OK,"render")

func porch():
	var door=Vector3(h.entry,.25,0.)
	place(door+Vector3.FORWARD*1.2,door+Vector3(.24,1.19,-3.36),door+Vector3(0,1.04,.5))

func room():
	var desk=Vector3(-h.width*.5+.65,.93,h.depth-.71)
	place(Vector3(h.width*.5-1.57,.24,h.depth-.86),desk+Vector3(.51,.78,-1.67),desk+Vector3(.14,.92,.4))

func finish_cycle(choice):
	t.clock.hour=22.
	t.set_apparitions_night(true)
	for id in t.ITEMS:t.interact(id)
	t.interact("hook")
	t.advance_echo(7.)
	t.player.position=Vector3(3.7,.14,-22.6)
	t.exploration.rite.turn(true)
	t.interact("ring")
	t.exploration.advance(t,2.8)
	if t.cycle==1:check(t.echo_caption.text.contains("四个名字"),"keeper remembers names")
	t.exploration.advance(t,3.4)
	t.interact("token")
	t.player.position=Vector3(120.45,32.1,-29.46)
	t.interact("drum")
	t.inner.advance(t,1.3)
	t.player.position=Vector3(119.8 if choice=="names" else 121.1,32.1,-24.52)
	check(t.choose_target()==choice,"rubbing "+choice)
	t.interact(choice)
	t.interact("rope")
	t.inner.advance(t,1.31)
	t.inner.advance(t,1.5)
	t.advance_time(.01)
	await process_frame

func run():
	if OS.get_cmdline_user_args().size():
		folder=OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(folder)
	t=load("res://scenes/one_night.tscn").instantiate()
	root.add_child(t)
	for i in 8:await physics_frame
	t.set_physics_process(false)
	t.player.set_physics_process(false)
	t.player.set_process(false)
	t.player.hide()
	t.journal.get_parent().hide()
	t.dwellings.resources[t.dwellings.ROOM]=load(t.dwellings.ROOM)
	h=t.dwellings.homes[11]
	t.arrived=true
	t.clock.hour=15.
	porch()
	check(t.greeting_lines()==t.chapter.dusk_dialogue and not h.opened,"first visit")
	await snap("door0")
	check(t.request_interaction("home/11/door"),"open guest room")
	h.set_open(true,true)
	room()
	await snap("desk0")
	check(t.request_interaction("home/11/trace"),"meal")
	porch()
	check(t.request_interaction("home/11/door"),"leave closed")
	h.set_open(false,true)
	t.interact("letter")
	t.interact("ledger")
	t.book.open(t,"ledger")
	await snap("ledger0")
	t.book.close()
	t.journal.get_parent().hide()
	check(t.save_game(file)==OK and t.load_game(file),"resume before cord")
	check(t.cycle==0 and not h.opened and t.passage.previous(t).is_empty(),"no memory on load")
	await finish_cycle("names")
	check(t.cycle==1 and h.opened and t.found.is_empty() and not t.state.run.has("houses"),"open without credit")
	check(t.greeting_lines()==t.chapter.return_dialogue,"keeper remembers")
	t.arrived=true
	t.clock.hour=15.
	porch()
	await snap("door1")
	room()
	check(h.content.has_node("GuestTag"),"named tag")
	await snap("desk1")
	t.interact("ledger")
	t.book.open(t,"ledger")
	var remark=t.book.pages[t.book.index].get("slip","")
	check(t.book.pages[t.book.index].remark.contains("复悬"),"original marginal clue retained")
	check(remark.contains("先取字条") and remark.contains("碗筷") and remark.contains("四个姓名"),"ledger "+remark)
	await snap("ledger1")
	t.book.close()
	t.journal.get_parent().hide()
	porch()
	check(t.request_interaction("home/11/door"),"close remembered door")
	h.set_open(false,true)
	check(t.save_game(file)==OK and t.load_game(file) and not h.opened,"saved closed overrides memory")
	room()
	check(h.content.has_node("GuestTag") and not t.state.run.houses[11].has("seen"),"not already investigated")
	check(t.request_interaction("home/11/trace") and t.echo_caption.text.contains("沈道长"),"resident recognizes guest")
	check(t.load_game(file),"restore before second inspection")
	t.arrived=true
	await finish_cycle("words")
	check(t.cycle==2 and not h.opened and not h.content.has_node("GuestTag"),"no invented visits")
	check(t.greeting_lines()==t.chapter.familiar_dialogue and t.passage.account(t).contains("挂灯"),"familiar greeting")
	var bad=State.new()
	check(bad.load_game(file),"snapshot")
	bad.memory.previous.door=3
	check(bad.save_game(file)==OK and not t.load_game(file) and t.cycle==2,"invalid lot rollback")
	bad.memory.erase("previous")
	check(bad.save_game(file)==OK and t.load_game(file) and t.cycle==1 and not h.opened,"legacy save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.queue_free()
	await process_frame
	OS.delay_msec(400)
	print("Return memory failures ",failures)
	quit(int(failures>0))
