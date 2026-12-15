extends SceneTree
var errors:=0
func _initialize():call_deferred("run")
func check(ok,what):
	if not ok:
		push_error(what)
		errors+=1

func run():
	var town=preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 6:await physics_frame
	town.set_physics_process(false)
	var p=town.player
	p.playback_enabled=false
	var clock=town.clock
	var ritual=town.inner
	var count=0
	for choice in ["names","words"]:
		town.arrived=true
		p.position=Vector3(120.45,32.1,-29.46)
		clock.hour=22.
		town.set_apparitions_night(true)
		check(town.choose_target()=="","Early ritual")
		for key in town.ITEMS:town.interact(key)
		town.interact("hook")
		var previous = p.position
		town.advance_echo(7.)
		p.position = Vector3(3.7,.14,-22.6)
		town.exploration.rite.turn(true)
		town.interact("ring")
		town.exploration.advance(town,6.2)
		town.interact("token")
		p.position = previous
		var light=town.hook_light
		check(town.choose_target()=="drum","Cannot reach west drum")
		town.interact("drum")
		check(ritual.lowering>0. and town.choose_target()=="","Rope not lowered yet")
		ritual.advance(town,1.3)
		check(ritual.armed and ritual.cord.visible,"Inner cord missing")
		clock.hour=5.999
		clock.advance(.2)
		check(town.cycle==count and town.found.size()==3 and town.ritual_done and ritual.armed,"Ordinary dawn reset the quest")
		check(town.choose_target()=="" and not town.innkeeper.night_active,"Ritual available by day")
		clock.hour=21.
		clock.morning_bell.stop()
		town.set_apparitions_night(true)
		p.position=Vector3(119.8 if choice=="names" else 121.1,32.1,-24.52)
		check(town.choose_target()==choice,"Wrong rubbing "+choice)
		town.interact(choice)
		check(town.choose_target()=="rope","Cord unreachable")
		town.interact("rope")
		ritual.advance(town,.5)
		check(town.cycle==count and ritual.veil.visible,"Missing transition")
		ritual.advance(town,1.)
		ritual.advance(town,1.5)
		await process_frame
		count+=1
		check(town.cycle==count and ritual.memory==choice and not ritual.armed and not ritual.veil.visible,"Wrong memory or cycle")
		check(not town.ritual_done and town.found.is_empty() and not is_instance_valid(light),"Stale ritual or lamp")
		for item in town.item_nodes.values():check(item.visible,"Hidden collectible")
		check(not town.arrived and p.position==p.spawn and town.get_node("Valley").last_safe==p.spawn,"Return position")
		check(not clock.is_night() and not town.innkeeper.night_active and town.echoes==0,"Stale night")
		check(town.journal.text.contains("信背"),"Memory not visible")
		for ghost in town.apparitions.get_children():check(not ghost.night_active,"Day ghost")
		print("Cycle ",count," retained ",ritual.memory)
	if not errors:print("PASS both imprints, ordinary dawn, inner cord and two complete resets")
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit(1 if errors else 0)
