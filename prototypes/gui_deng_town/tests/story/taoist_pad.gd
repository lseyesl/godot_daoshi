extends SceneTree
## Exercise the real viewport handlers without a physical gamepad.
var errors=0
func _initialize():call_deferred("run")
func check(ok,detail):
	if not ok:
		errors+=1
		push_error(detail)

func button(which,down):
	var event=InputEventJoypadButton.new()
	event.button_index=which
	event.pressed=down
	event.device=0
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(which):
	button(which,true)
	button(which,false)

func run():
	var t=load("res://scenes/main.tscn").instantiate()
	t.capture_mouse=false
	root.add_child(t)
	t.clock.hour=21.
	t.set_apparitions_night(true)
	for i in 30:await physics_frame
	var a=t.survival.skills
	var page=a.page
	tap(JOY_BUTTON_B)
	check(a.cooldown>0.,"pad bell")
	tap(JOY_BUTTON_LEFT_STICK)
	check(a.bell_time==0 and a.delay==0,"cancel queued chime")
	check(paused and page.visible,"open on stick click")
	tap(JOY_BUTTON_DPAD_RIGHT)
	check(page.kind==1,"choose")
	tap(JOY_BUTTON_B)
	check(not paused and t.survival.fires.count==3,"cancel")
	tap(JOY_BUTTON_LEFT_STICK)
	button(JOY_BUTTON_A,true)
	var path=page.GLYPHS[0]
	for i in range(1,path.size()):
		var gap=path[i]-path[i-1]
		var dir=gap.normalized()
		var x="strafe_left" if dir.x<0 else "strafe_right"
		var y="move_forward" if dir.y<0 else "move_back"
		Input.action_press(x,absf(dir.x))
		Input.action_press(y,absf(dir.y))
		for j in 30:page._process(gap.length()/149./30.)
		Input.action_release(x)
		Input.action_release(y)
	button(JOY_BUTTON_A,false)
	check(page.complete and t.survival.fires.count==3,"no cost until second press")
	button(JOY_BUTTON_A,true)
	check(paused,"hold confirmation without jumping")
	button(JOY_BUTTON_A,false)
	check(not paused and t.survival.fires.count==2,"confirm")
	if paused:page.close()
	for i in 25:await physics_frame
	check(t.player.jump_time<0.,"confirm does not jump")
	print("Gamepad failures ",errors)
	t.queue_free()
	for i in 5:await process_frame
	OS.delay_msec(400)
	quit(int(errors>0))
