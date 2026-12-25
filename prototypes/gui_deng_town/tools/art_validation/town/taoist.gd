extends SceneTree
## Replay through viewport events. Only seed time and starting point.
var town
var page
var hz:=12
func _initialize():call_deferred("run")

func hold(seconds):
	for i in roundi(seconds*hz):await process_frame

func key(code):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.pressed=down
		root.push_input(e,true)
	print("key ",OS.get_keycode_string(code)," ",town.survival.message," ",town.survival.fires.count," ",paused)

func mouse(at,button=false,down=false):
	var e=InputEventMouseButton.new() if button else InputEventMouseMotion.new()
	e.position=page.origin()+at*page.zoom()
	if button:
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
	root.push_input(e,true)

func run():
	town=load("res://scenes/main.tscn").instantiate()
	town.capture_mouse=false
	root.add_child(town)
	town.clock.hour=20.3
	town.set_apparitions_night(true)
	var p=town.player
	p.reset_at(Vector3(2,.14,-21))
	p.orbit_yaw=.18
	p.orbit_pitch=-.14
	p.update_camera()
	page=town.survival.skills.page
	await hold(1.)
	print("start ",p.global_position," ",town.exploration.focus," ",town.innkeeper.global_position," ",town.survival.skills.available(town))
	key(KEY_B)
	await hold(2.45)
	key(KEY_B)
	await hold(1.5)
	key(KEY_C)
	if not paused:
		quit(1)
		return
	await hold(.85)
	var path=page.GLYPHS[0]
	mouse(path[0],true,true)
	for i in range(1,path.size()):
		for j in 8:
			var at=path[i-1].lerp(path[i],(j+1)*.125)
			mouse(at+Vector2(2*sin(j*.9),2*cos(j)))
			await process_frame
	mouse(path[-1],true,false)
	print("stroke ",page.complete," ",page.note)
	await hold(1.)
	key(KEY_ENTER)
	await hold(1.4)
	Input.action_press("move_forward")
	await hold(1.)
	Input.action_release("move_forward")
	await hold(.65)
	var ok=not paused and town.survival.fires.count==2 and town.survival.skills.timers[0]>0.
	print("demo ",ok," ",p.global_position)
	town.queue_free()
	for i in 3:await process_frame
	OS.delay_msec(400)
	quit(int(not ok))
