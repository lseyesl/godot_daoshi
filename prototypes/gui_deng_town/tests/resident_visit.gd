extends SceneTree
var errors=0
func _initialize():call_deferred("run")
func check(condition,message):
	if not condition:
		errors+=1
		push_error(message)
func run():
	var demo=load("res://addons/resident_catalog/visit.tscn").instantiate()
	root.add_child(demo)
	var town=demo.town
	for i in 25:await physics_frame
	for id in range(1,48):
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
			demo.set_time(true)
			check(town.clock.is_night(),"night")
			check(town.request_interaction("home/9/trace"),"inspect from spawn")
			check(town.state.run.get("houses",{}).get(9,{}).get("seen")==2,"night bit")
			demo.reset_reading()
			check(not town.state.run.get("houses",{}).get(9,{}).has("seen"),"reset preview")
	demo.queue_free()
	await process_frame
	OS.delay_msec(400)
	print("Visit 47 plots errors ",errors)
	quit(int(errors>0))
