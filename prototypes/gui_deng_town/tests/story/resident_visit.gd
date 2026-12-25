extends SceneTree
var errors=0
func _initialize():call_deferred("run")
func check(condition,message):
	if not condition:
		errors+=1
		push_error(message)
func run():
	# Only modify the resource in this test process, never the project file.
	var db=preload("res://scenes/interiors/residents.tres")
	var events=[]
	db.edits[9]=["barrel","木桶","一只旧桶。","桶里映着月亮。"]
	db.metadata_by_id["home/09"]={"tags":"渡口","story":"ferry.return","mode":3}
	var demo=load("res://addons/resident_catalog/visit.tscn").instantiate()
	root.add_child(demo)
	var town=demo.town
	town.dwellings.story_entered.connect(func(story,lot,asset,dark):events.append([story,lot,asset,dark]))
	for i in 25:await physics_frame
	# Wait for cold room resources before testing the first trace target.
	for i in 120:
		if town.dwellings.resources.has(town.dwellings.ROOM):break
		await physics_frame
	for id in range(1,51):
		demo.lot=id
		demo.locate()
		for i in 15:await physics_frame
		var pos=town.player.global_position
		if id==1 or id==30:
			var region=town.regions.inn if id==1 else town.regions.shop
			print(id," ",pos)
			check(region.contains(pos),"handmade %d"%id)
		else:
			check(town.dwellings.inside==id and town.player.is_on_floor(),"visit %d at %s"%[id,pos])
			if id!=3:check(town.choose_target()=="home/%d/trace"%id,"target %d %s"%[id,town.choose_target()])
		if id==9:
			demo.set_time(false)
			check(not town.clock.is_night(),"day")
			check(town.dwellings.homes[9].content.has_node("DisplayProp"),"runtime placement")
			check(town.request_interaction("home/9/trace") and events.is_empty(),"day locked")
			demo.set_time(true)
			check(town.clock.is_night(),"night")
			check(town.request_interaction("home/9/trace"),"inspect from spawn")
			check(town.state.run.get("houses",{}).get(9,{}).get("seen")==3,"both bits")
			check(events==[["ferry.return",9,"parts/barrel",true]],"entry event")
			check(town.request_interaction("home/9/trace") and events.size()==1,"once per phase")
			var path="user://catalog-visit-%d.save"%OS.get_process_id()
			check(town.save_game(path)==OK,"save event")
			demo.reset_reading()
			check(town.load_game(path),"restore event")
			DirAccess.remove_absolute(path)
			demo.locate()
			for i in 15:await physics_frame
			check(town.request_interaction("home/9/trace") and events.size()==1,"no replay after load")
			demo.reset_reading()
			check(not town.state.run.get("houses",{}).get(9,{}).has("seen"),"reset preview")
			check(town.request_interaction("home/9/trace") and events.size()==2,"retry")
	demo.queue_free()
	await process_frame
	OS.delay_msec(400)
	print("Visit 50 plots errors ",errors)
	quit(int(errors>0))
