extends SceneTree
## Walk both branches with the real character controller. No teleport or quest writes.
const PLAN=preload("res://terrain/plan.gd")
var town
var p
var failed:=false
func _initialize():call_deferred("run")

func fail(reason:String):
	if not failed:push_error("%s at %s hour %.2f target %s"%[reason,p.position,town.clock.hour,town.choose_target()])
	failed=true

func walk(points:Array):
	if failed:return
	Input.action_press("run")
	Input.action_press("move_forward")
	for dest in points:
		var goal:=Vector2(dest[0],dest[1])
		for tick in 900:
			var diff:=goal-Vector2(p.position.x,p.position.z)
			if diff.length()<.17:break
			p.orbit_yaw=atan2(-diff.x,-diff.y)
			await physics_frame
			if tick==899:
				for i in p.get_slide_collision_count():print(p.get_slide_collision(i).get_collider().get_path())
				fail("Blocked toward "+str(goal))
		if failed:break
	Input.action_release("move_forward")
	Input.action_release("run")
	for i in 24:await physics_frame

func mock_button(side:int,key:String,down:bool):
	var rig=p.xr
	assert(rig.simulated)
	rig.read_buttons()
	rig.mock_trackers[side].set_input(key,down)
	rig.apply_buttons(rig.read_buttons())

func action(id:String,wait:=12):
	if failed:return
	for i in wait:
		if town.choose_target()==id and (id!="ring" or town.exploration.rite.available(town)):break
		await physics_frame
	if town.choose_target()!=id:
		fail("Unreachable "+id)
		return
	if p.xr:
		if id=="ring":
			mock_button(1,"ax_button",true)
			mock_button(1,"ax_button",false)
		mock_button(1,"trigger_click",true)
		await physics_frame
		mock_button(1,"trigger_click",false)
		await physics_frame
		print("XR reached ",id)
		return
	if id=="ring":
		var key:=InputEventKey.new()
		key.keycode=KEY_LEFT
		key.pressed=true
		town._input(key)
	Input.action_press("interact")
	await physics_frame
	Input.action_release("interact")
	await physics_frame
	print("Reached ",id," ",p.position," hour ",town.clock.hour)

func cycle(choice:String):
	var entry:=[]
	for z in range(102,24,-2):entry.append([town.get_node("Valley").lane(z),z])
	var bridge_first:bool=choice=="words" and town.has_method("can_wait")
	await walk(entry+PLAN.ROADS[0][2].slice(0,6))
	if bridge_first:
		await walk([[2,-12],[.9,-13.9],[-4.8,-16],[-2,-19],[2.3,-22.5],[3.7,-22.6]])
		await action("hook")
		if not town.state.run.get("scorch",false) or town.ritual_done or not town.found.is_empty():
			fail("Bridge investigation must not grant quest items")
		town.book.open(town,town.last_page)
		if town.book.pages[town.book.index].id!="scorch":fail("Missing hook scrap")
		town.book.close()
		await walk([[2.3,-22.5],[-2,-19],[-4.8,-16],[-7.5,-14]])
	else:
		await walk([[.65,-8.5],[-2.8,-8.45]])
		await action("ledger")
		await walk([[.65,-8.5],[2,-8.5],[2,-12],[.9,-13.9],[-7.5,-14]])
	await walk([[-7.5,-10.4],[-9,-10.4]])
	await action("letter")
	await walk([[-8.24,-10.98]])
	await action("old_lantern")
	if bridge_first:
		await walk([[-7.5,-10.4],[-7.5,-14],[.9,-13.9],[2,-12],[2,-8.5],[.65,-8.5],[-2.8,-8.45]])
		await action("ledger")
		await walk([[.65,-8.5],[2,-8.5],[2,-12],[.9,-13.9]])
		await walk([[-4.8,-16],[-2,-19],[2.3,-22.5],[3.7,-22.6]])
	else:
		await walk([[-7.5,-10.4],[-7.5,-14],[-4.8,-16],[-2,-19],[2.3,-22.5],[3.7,-22.6]])
	if town.has_method("can_wait"):
		await action("dusk")
		if not town.pending_exchange and not town.exchange.active:fail("Missing greeting")
		for frame in 1900:
			if not town.pending_exchange and not town.exchange.active and not town.encounter.active:break
			await physics_frame
	await action("hook")
	await action("ring",1500)
	await action("token",430)
	await walk([[14,-22.5],[14,-29],[11.6,-29]])
	if not failed and not town.exploration.rite.visited:fail("Ferry never visited")
	var trail:=[]
	for pt in PLAN.TRAIL:trail.append([pt[0],pt[2]])
	await walk([[14,-29],[14,-22.5],[14,-17],[16,-14]]+trail+[[106,-27],[120.45,-27],[120.45,-29.46]])
	await action("drum",540)
	await walk([[120.45,-27],[119.8 if choice=="names" else 121.1,-24.52]])
	await action(choice,180)
	if town.has_meta("campaign"):
		await action("rope")
		if town.inner.age>=0. or town.pull_left<=0.:fail("premature passage")
		await walk([[120.45,-27]])
		if town.pull_left>0.:fail("did not cancel on leaving")
		await walk([[119.8 if choice=="names" else 121.1,-24.52]])
		await action("rope")
	await action("rope")
	if failed:return
	for i in 184:await physics_frame
	if town.inner.memory!=choice or not town.found.is_empty() or town.ritual_done or town.exploration.rite.visited or p.position.distance_to(p.spawn)>.5:
		fail("Incomplete cycle reset "+choice)

	if town.has_method("can_wait"):
		town.book.open(town,town.last_page)
		var pages=town.book.pages
		if pages.size()!=2 or pages[0].id!="invitation" or pages[1].id!="memory" or pages[1].body!=town.cues.line("memory",choice) or town.last_page!="invitation":
			fail("Stale evidence after return "+choice)
		town.book.close()

func run():
	if "campaign" in OS.get_cmdline_user_args():town=preload("res://scenes/systems/campaign.tscn").instantiate()
	else:town=preload("res://scenes/one_night.tscn").instantiate() if "chapter" in OS.get_cmdline_user_args() else preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	p=town.player
	for i in 6:await physics_frame
	for choice in ["names","words"]:
		await cycle(choice)
		if failed:break
	if not failed and town.cycle!=2:fail("Wrong cycle count")
	if not failed:print("PASS two full cycles, real movement and interaction, both memories")
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit(int(failed))
