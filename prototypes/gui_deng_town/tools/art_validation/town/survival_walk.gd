extends "res://tools/art_validation/town/atmosphere_walk.gd"
## Extend the real arrival and return route. Never assign a clock, player position or quest flag.
var escape:=false
func run():
	escape=OS.has_environment("GUI_DENG_ESCAPE_TEST")
	await super.run()

func see(id,yaw,pitch=-.14):
	var destination=out
	out=""
	await super.see(id,yaw,pitch)
	out=destination
	if id!="16-turn" or failed:return
	if out:
		for layer in town.find_children("*","CanvasLayer",true,false):layer.show()
	var s=town.survival
	if s.fires.count!=3:fail("normal walk lost fire")
	for i in 1400:
		if "回应" in s.hint:break
		await physics_frame
	print("gate ",s.hint)
	if not "回应" in s.hint:
		fail("no warning")
		return
	await super.see("01-warning",0.)
	if out:
		for show in [true,false]:
			var event=InputEventAction.new()
			event.action="field_guide"
			event.pressed=true
			Input.parse_input_event(event)
			for j in 3:await process_frame
			if town.field_guide.opened!=show:
				fail("guide")
				paused=false
				return
			event=event.duplicate()
			event.pressed=false
			Input.parse_input_event(event)
			if show:
				RenderingServer.force_draw(false)
				RenderingServer.force_draw(false)
				if root.get_texture().get_image().save_png(out+"/00-guide.png")!=OK:fail("guide capture")
	Input.action_press("answer_echo")
	await super.see("02-cancel",0.)
	Input.action_release("answer_echo")
	await physics_frame
	if s.fires.count!=3:fail("cancel")
	for n in [2,1,0]:
		Input.action_press("answer_echo")
		for i in 124:await physics_frame
		Input.action_release("answer_echo")
		await physics_frame
		print("answer ",s.fires.count," ",s.hint)
		if s.fires.count!=n:
			fail("answer")
			return
		if n==2:await super.see("03-ember",0.)
		if n==1:
			if not s.shadow.actor or not s.shadow.actor.visible:
				fail("no watcher")
				return
			var gap=s.shadow.actor.global_position-p.global_position
			await super.see("04-watcher",atan2(-gap.x,-gap.z)+.1)
	if s.fires.grace<=0.:fail("missing escape")
	await super.see("05-danger",p.orbit_yaw)
	if escape:
		Input.action_press("burn_ward")
		await physics_frame
		await physics_frame
		Input.action_release("burn_ward")
		if s.fires.count!=3 or s.fires.charm or s.shadow.actor.visible:fail("ward")
		for j in 3:
			Input.action_press("answer_echo")
			for i in 126:await physics_frame
			Input.action_release("answer_echo")
			for i in 3:await physics_frame
		if s.fires.count!=0:fail("second encounter")
		var road=PLAN.ROADS[0][2]
		await walk(road.slice(2,5)+[[2,-4.3],road[5],[.65,-8.5],[-1.65,-9.15]])
		if s.shadow.actor.visible or not s.refuge.near(town):fail("incense proximity")
		for i in 330:await physics_frame
		if s.fires.count!=3 or s.fires.charm:fail("rest")
		Input.action_press("answer_echo")
		await physics_frame
		await physics_frame
		Input.action_release("answer_echo")
		if not s.fires.charm:fail("replenish")
		if out:await super.see("07-refuge",.0,-.22)
		print("Escape ",s.hint)
		await walk([[.65,-8.5],[2,-8.5],[2,-4.3]])
		return
	for i in 750:
		if town.cycle>0:break
		await physics_frame
	if town.cycle!=1 or not town.found.is_empty() or s.fires.count!=3 or p.position.distance_to(p.spawn)>.5 or not s.ash or not s.ash.visible:
		fail("failed return")
	await super.see("06-return",0.)
