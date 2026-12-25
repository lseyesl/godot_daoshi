extends SceneTree
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)

func run():
	var town = preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 6:
		await physics_frame
	town.set_physics_process(false)
	var p = town.player
	p.playback_enabled = false
	var director = town.exploration
	var rite = director.rite
	var hook := Vector3(3.7,.14,-22.6)
	p.position = hook
	town.arrived = true
	town.clock.hour = 12.
	town.set_apparitions_night(false)
	for item in town.ITEMS:
		town.interact(item)
	town.advance_echo(7.)
	town.interact(town.choose_target())
	var lamp = town.hanging_lantern
	var left := InputEventKey.new()
	left.keycode = KEY_LEFT
	left.pressed = true
	var right := InputEventJoypadButton.new()
	right.button_index = JOY_BUTTON_DPAD_RIGHT
	right.pressed = true
	town._input(left)
	town.interact("ring")
	check(not rite.active() and not rite.hill,"daytime ritual")
	town.clock.hour = 22.
	town.set_apparitions_night(true)
	director.advance(town,9.)
	check(not rite.active() and town.choose_target()=="ring","automatic trigger")
	town._input(left)
	check(rite.hill and rite.beam.global_basis.z.x>0.,"keyboard hill")
	town._input(right)
	check(not rite.hill and rite.beam.global_basis.z.x<0.,"dpad bridge")
	town.interact(town.choose_target())
	director.advance(town,.7)
	town._input(left)
	check(town.innkeeper.visual.socket_index("left_hand")>=0 and rite.cord.visible and absf(lamp.rotation.z)>.1 and not rite.hill and rite.bell.stream==rite.tones[0],"wrong reaction")
	# Replace both visuals during the pull; neither the cord nor the quest owns a rig.
	var keeper = town.innkeeper.visual
	var keeper_profile = keeper.active
	var player_profile = p.character_profile
	check(keeper.switch_profile(preload("res://characters/ferry_worker.tres")),"mid-pull swap")
	check(p.switch_profile(preload("res://characters/paper_artisan.tres")),"mid-quest player")
	director.advance(town,.1)
	var endpoint: Vector3 = rite.cord.global_position-rite.cord.global_basis.z*.5
	check(rite.cord.visible and endpoint.distance_to(keeper.socket_transform("left_hand").origin)<.002,"cord rebind")
	check(town.ritual_done and town.hanging_lantern==lamp and town.found.size()==3,"lost quest")
	for m in 2:
		for a in 2:
			var choice = preload("res://characters/combinations.gd").make(m,a)
			check(keeper.switch_profile(choice) and p.switch_profile(choice),"matrix swap")
			rite.grip(town,1.)
			endpoint = rite.cord.global_position-rite.cord.global_basis.z*.5
			check(endpoint.distance_to(keeper.socket_transform("left_hand").origin)<.002,"matrix grip")
			check(town.ritual_done and town.hanging_lantern==lamp and town.found.size()==3,"matrix state")
	check(keeper.switch_profile(keeper_profile) and p.switch_profile(player_profile),"restore both")
	director.advance(town,2.9)
	check(director.bridge.count==7 and not rite.token.visible,"wrong route")
	director.advance(town,4.)
	check(rite.available(town) and not rite.cord.visible and lamp==town.hanging_lantern and town.innkeeper.night_active,"retry blocked")
	town._input(left)
	town.interact("ring")
	director.advance(town,5.3)
	town.clock.hour = 6.
	town.set_apparitions_night(false)
	check(not rite.active() and not rite.token.visible and not rite.seal.visible,"dawn interrupted drop")
	town.clock.hour = 22.
	town.set_apparitions_night(true)
	town.interact("ring")
	director.advance(town,3.7)
	town.keeper_face._process(.4)
	check(town.keeper_face.active=="grief" and town.keeper_face.speech>0.,"keeper farewell")
	check(rite.steps==7 and rite.prints[6].visible and rite.bell.stream==rite.tones[1],"hill steps")
	director.advance(town,2.5)
	check(rite.seal.visible and rite.token.visible and not town.innkeeper.figure.visible,"release")
	town.clock.hour = 7.
	town.set_apparitions_night(false)
	town.clock.hour = 22.
	town.set_apparitions_night(true)
	check(not town.innkeeper.night_active and town.choose_target()=="token","next night")
	p.position = Vector3(120.45,32.1,-29.46)
	town.interact("token")
	check(town.choose_target()=="" and rite.token.visible,"remote pickup or premature drum")
	p.position = hook
	town.interact(town.choose_target())
	town.interact("ring")
	check(not rite.token.visible and rite.stage==rite.Stage.TAKEN and "渡口" in town.journal.text,"pickup")
	p.position = town.apparitions.get_node("FerryWorker").position
	director.advance(town,.1)
	check(rite.visited and "旧寺" in town.journal.text,"ferry")
	town.inner.return_to_gate(town)
	check(not rite.released() and not rite.hill and not rite.visited and not rite.seal.visible,"loop")
	if not failures:
		print("PASS manual bell, keyboard and D-pad, wrong route, retry, dawn, release, overnight token, ferry and reset")
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit(int(failures>0))
