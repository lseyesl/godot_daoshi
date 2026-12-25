extends "res://tools/art_validation/town/atmosphere_walk.gd"
## Continuous input, natural clock. Detour at the inn before rejoining the street.
var room
var bridge=[[.9,-13.9],[-4.8,-16],[-2,-19],[2.3,-22.5]]

func answer(id:String,expected:int):
	var s=town.survival
	var nameplate=room.VOICE if room.inside else room.NAMES[id]
	for i in 640:
		if s.hint.contains(nameplate):break
		await physics_frame
	print(id," prompt ",s.hint)
	if not s.hint.contains(nameplate):
		fail("missing warning "+id)
		return
	fire_input("answer_echo",true)
	for i in 126:
		await physics_frame
	fire_input("answer_echo",false)
	for i in 4:await physics_frame
	print(id," reward ",s.hint," / ",room.stage(town))
	if room.stage(town)!=expected:fail("reward "+id)
	if id=="keeper":
		var driver=town.keeper_face
		print("Keeper expression ",driver.active," speech ",driver.speech)
		if driver.active!="doubt" or driver.speech<=0.:fail("keeper did not respond")

func see(id,yaw,pitch=-.14):
	var folder=out
	if p.desktop_eye() and out and id in ["01-pass","06-inn","07-door","08-place","11-seat","14-lane"]:
		for layer in town.find_children("*","CanvasLayer",true,false):layer.show()
	else:out=""
	await super.see(id,yaw,pitch)
	out=folder
	if id=="11-seat" and not failed:
		await walk([[-4.48,-9.32],[-4.55,-10.]])
		await super.see("00-original",.26)
		await walk([[-4.48,-9.32],[-2.8,-8.45]])
	if id!="13-back" or failed:return
	room=town.survival.room
	if out:
		for layer in town.find_children("*","CanvasLayer",true,false):layer.show()
	if room.stage(town)!=0 or town.survival.fires.count!=3:fail("forced risk")
	if p.desktop_eye():
		await walk([[2,-8.5],[2,-12]]+bridge.slice(0,3)+[[-.15,-21.]])
		await super.see("01-approach",-.78)
		if town.survival.hint.contains(room.NAMES.keeper):fail("early keeper invitation")
		await walk([bridge.back()])
	else:await walk([[2,-8.5],[2,-12]]+bridge)
	await super.see("01-keeper",.25)
	fire_input("answer_echo",true)
	for i in 32:await physics_frame
	fire_input("answer_echo",false)
	for i in 3:await physics_frame
	if town.survival.fires.count!=3:fail("cancelled answer")
	await answer("keeper",1)
	if failed:return
	await super.see("02-reply",.25)
	var reverse=bridge.duplicate()
	reverse.reverse()
	reverse.pop_front()
	await walk(reverse+[[2,-11.5]])
	await walk([[2,-8.5],[.65,-8.5],[-2.8,-8.45],[-4.48,-9.32],[-4.55,-10.]])
	await super.see("02-seam",.26)
	if town.choose_target()=="fourth/enter":fail("seam opened too early")
	await walk([[-4.48,-9.32],[-2.8,-8.45],[.65,-8.5],[2,-8.5],[2,-11.5]])
	await super.see("03-window",PI*.5)
	if p.desktop_eye():
		for i in 320:
			if room.threshold.paper.visible:break
			await physics_frame
		if not room.threshold.paper.visible:fail("missing fourth beat")
		await super.see("03-beat",PI*.5)
	await answer("pane",2)
	if failed:return
	await walk([[2,-8.5],[.65,-8.5],[-2.8,-8.45],[-4.48,-9.32],[-4.55,-10.]])
	await super.see("04-door",.26)
	await action("fourth/enter")
	if failed:return
	await super.see("05-room",.08,-.19)
	var desk=room.guest.to_global(Vector3(.54,0,-1.48))
	await walk([[desk.x,desk.z]])
	if p.desktop_eye():await super.see("05-desk",-.17,-.42)
	await action("fourth/book")
	await super.see("06-book",-.17,-.28)
	if p.desktop_eye():
		if town.choose_target()!="":fail("desk interaction leaked")
		for j in 90:
			if room.vibration>0.:break
			await physics_frame
		if room.vibration<=0.:fail("missing knock")
		await super.see("06-listen",PI)
	var voice=OS.has_environment("FIRE_VOICE")
	if voice:
		await answer("promise",4)
		if town.survival.fires.count!=0:fail("last loan")
		await check_wrist(0)
		await super.see("07-voice",PI)
		fire_input("recall_fire",true)
		for j in 3:await physics_frame
		fire_input("recall_fire",false)
		if town.survival.fires.count!=3:fail("recall")
		await check_wrist(3)
	if p.desktop_eye():
		if town.request_interaction("fourth/leave"):fail("remote exit")
		await super.see("08-turn",PI)
		var exit_point=room.guest.to_global(Vector3(0,0,2.72))
		await walk([[exit_point.x,exit_point.z]])
		await super.see("09-handle",PI)
	await action("fourth/leave")
	if failed:return
	await walk([[-4.48,-9.32],[-2.8,-8.45]])
	for i in 320:await physics_frame
	if voice:
		await walk([[.65,-8.5],[2,-8.5],[2,-4.3]])
		return
	if town.survival.fires.count!=1 or room.stage(town)!=3:fail("rest cleared loans")
	await walk([[.65,-8.5],[2,-8.5],[2,-12]]+bridge)
	await answer("promise",4)
	if failed:return
	await super.see("07-last",.25)
	fire_input("recall_fire",true)
	for j in 3:await physics_frame
	fire_input("recall_fire",false)
	if town.survival.fires.count!=3:fail("outdoor recall")
	if out:
		for show in [true,false]:
			var event=InputEventAction.new()
			event.action="field_guide"
			event.pressed=true
			Input.parse_input_event(event)
			for j in 3:await process_frame
			event=event.duplicate()
			event.pressed=false
			Input.parse_input_event(event)
			if town.field_guide.opened!=show:
				paused=false
				fail("guide")
				return
			if show:
				RenderingServer.force_draw(false)
				if root.get_texture().get_image().save_png(out+"/08-memory.png")!=OK:fail("guide capture")
	await walk(reverse+[[2,-12],[2,-8.5],[2,-4.3]])
	if town.found.keys()!=["ledger"] or town.ritual_done or town.cycle!=0:fail("quest changed")

func fire_input(key:String,down:bool):
	if p.xr:mock_button(0,"trigger_click" if key=="answer_echo" else "ax_button",down)
	elif down:Input.action_press(key)
	else:Input.action_release(key)

func check_wrist(count:int):
	if not p.xr:return
	await physics_frame
	var wrist=p.xr.left_hand.wrist
	if not wrist.visible or wrist.state!=Vector2i(count,town.survival.fires.loans.size()):fail("wrist fire count")
	print("XR wrist ",count)
