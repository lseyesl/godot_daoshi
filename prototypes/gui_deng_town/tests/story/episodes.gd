extends SceneTree
const Book=preload("res://story/episodes.gd")
const EpisodePanel=preload("res://addons/episode_editor/panel.gd")
var errors:=0
var demo
var town
var system
var captures:=""
func _initialize():call_deferred("run")

func check(ok,message):
	if not ok:
		push_error(message)
		errors+=1

func settle(frames=18):
	for i in frames:await physics_frame

func inspect():
	check(town.request_interaction("home/%d/trace"%demo.lot),"inspect %d"%demo.lot)

func snap(name):
	if captures=="":return
	for i in 3:
		await process_frame
		RenderingServer.force_draw(true)
	check(root.get_texture().get_image().save_png(captures.path_join(name+".png"))==OK,name)

func run():
	if OS.get_cmdline_user_args():captures=OS.get_cmdline_user_args()[0]
	var path="user://episode-%d.tres"%OS.get_process_id()
	# Authors can edit or remove the example; keep a private route for regression.
	var book=Book.new()
	var source=preload("res://scenes/interiors/residents.tres")
	var example={"id":"silk.thread","title":"一线还家","enabled":false,"steps":[],"ending":"她剪断了线。沈照袖口里，又长出一截红来。"}
	for row in [[9,1,1,"","药方背面写着：入夜，循红线去西巷第二十二户。"],[22,2,2,"PaperArtisan","线头缠在她指上。她低声说，替我把那张药方送回去。"],[9,2,3,"","药屉里放着一把剪子，刃口还沾着水。"]]:
		var s=Book.step(row[0],source)
		s.phase=row[1]
		s.effect=row[2]
		s.ghost=row[3]
		s.text=row[4]
		example.steps.append(s)
	book.stories=[example]
	if captures!="":book.stories=load("res://story/episodes.tres").stories.duplicate(true)
	check(ResourceSaver.save(book,path)==OK,"copy")
	var panel=EpisodePanel.new()
	panel.file=path
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.show_step(1)
	await snap("panel")
	panel.duplicate_story()
	panel.uid.text="second"
	panel.update_data()
	panel.insert_step()
	panel.clue.text="试验"
	panel.update_data()
	panel.move(-1)
	check(panel.items[1].steps[0].text=="试验","move")
	panel.remove_step()
	panel.enabled.button_pressed=true
	panel.select(0)
	panel.enabled.button_pressed=true
	panel.save_all()
	check(panel.dirty and "冲突" in panel.note.text,"conflict")
	panel.enabled.button_pressed=false
	panel.select(1)
	panel.ghost.select(1)
	panel.update_data()
	panel.save_all()
	check(panel.dirty and "夜间" in panel.note.text,"day ghost")
	panel.ghost.select(0)
	panel.update_data()
	panel.save_all()
	panel.reload_data()
	check(panel.items.size()==2 and panel.items[1].enabled,"save and reopen")
	panel.select(1)
	panel.erase_current()
	panel.create()
	panel.save_all()
	check(panel.dirty,"empty id")
	panel.erase_current()
	panel.save_all()
	var selected=[]
	panel.play.connect(func(row):selected.append(row))
	panel.preview()
	check(selected.size()==1 and selected[0].enabled and not panel.items[0].enabled,"isolated preview")
	var config=ConfigFile.new()
	config.set_value("demo","story",selected[0])
	check(config.save(path+".cfg")==OK and config.load(path+".cfg")==OK,"demo roundtrip")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path+".cfg")
	panel.queue_free()
	await process_frame
	demo=load("res://addons/episode_editor/demo.tscn").instantiate()
	demo.item=config.get_value("demo","story")
	root.add_child(demo)
	town=demo.town
	system=town.episodes
	var id=demo.item.id
	var events=[]
	system.advanced.connect(func(key,count,done):events.append([key,count,done]))
	await settle(32)
	demo.lot=22
	demo.night=true
	demo.locate()
	await settle()
	inspect()
	check(system.progress(id)==0,"early visit")
	demo.next()
	await settle()
	demo.set_time(true)
	inspect()
	check(system.progress(id)==0,"wrong time")
	demo.set_time(false)
	inspect()
	check(system.progress(id)==1 and system.light and not system.ghost,"day")
	await snap("day")
	inspect()
	check(system.progress(id)==1,"no duplicate")
	check(town.save_game(path)==OK,"save progress")
	demo.next()
	await settle()
	inspect()
	check(system.progress(id)==2 and system.ghost and system.ghost.visual.active,"night ghost")
	system.advance(1.2)
	await snap("night")
	for actor in Book.GHOSTS:
		if actor=="":continue
		var test_step=demo.item.steps[1].duplicate()
		test_step.ghost=actor
		system.present(test_step,town.dwellings.homes[22].content,true,"")
		check(system.ghost and system.ghost.visual.active,"character "+actor)
	demo.set_time(false)
	await settle(2)
	check(not system.ghost and not system.light,"sunrise cleanup")
	check(town.load_game(path) and system.progress(id)==1,"restore")
	DirAccess.remove_absolute(path)
	demo.next()
	await settle()
	inspect()
	check(system.progress(id)==2,"resume")
	demo.next()
	await settle()
	inspect()
	check(system.progress(id)==3,"finish")
	system.advance(6.1)
	check(town.captions.entries.episode[1]==demo.item.ending,"ending")
	await snap("ending")
	check(events==[[id,1,false],[id,2,false],[id,2,false],[id,3,true]],"second step replayed only after restoring earlier save")
	var event_count=events.size()
	system.advance(6.2)
	inspect()
	check(not system.active_lot and system.progress(id)==3,"no replay")
	check(town.captions.entries.resident[1]==demo.item.ending and events.size()==event_count,"reread ending")
	town.inner.return_to_gate(town)
	check(system.progress(id)==0,"cycle")
	var homes=town.dwellings.RECORDS
	homes.metadata_by_id["home/09"]={"tags":"","story":id,"mode":1}
	demo.next()
	await settle()
	inspect()
	check(system.progress(id)==1,"catalog first entry")
	check(not system.valid({id:{"count":-2}}),"bad progress")
	var enabled_story=demo.item.duplicate(true)
	demo.queue_free()
	await process_frame
	if captures=="":
		var ledger=preload("res://story/episodes.tres")
		ledger.stories=[enabled_story]
		for scene in ["main","one_night"]:
			var instance=load("res://scenes/"+scene+".tscn").instantiate()
			root.add_child(instance)
			await settle(8)
			check(instance.episodes.routes.has(id),"enabled in "+scene)
			var h=instance.dwellings.homes[9]
			instance.clock.hour=14.
			instance.player.reset_at(h.to_global(Vector3(h.width*.5-1.38,.24,h.depth-1.56)))
			await settle(24)
			check(instance.request_interaction("home/9/trace") and instance.episodes.progress(id)==1,"first clue in "+scene)
			print(scene,"  enabled story ",id,"  progress ",instance.episodes.progress(id))
			instance.queue_free()
			await process_frame
	print("Episode editor, early visit, day/night, manifestation, save/load, ending, cycle and catalog entry: errors ",errors)
	OS.delay_msec(350)
	quit(int(errors>0))
