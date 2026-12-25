extends SceneTree
## Run at real time. Record Master, no isolated sound playback.
var t
var stamp:=0
var label=""
func _initialize():call_deferred("run")

func event(id,at):
	print(label," ",(Time.get_ticks_msec()-stamp)/1000.," s ",id," at ",at," blocked=",t.horror_audio.sound.blocked)

func run():
	var args=OS.get_cmdline_user_args()
	label=args[0]
	seed(297)
	ProjectSettings.set_setting("guideng/audio_horror/enabled",label!="before")
	t=preload("res://scenes/main.tscn").instantiate()
	t.capture_mouse=false
	root.add_child(t)
	for i in 20:await physics_frame
	t.clock.hour=21.
	t.set_apparitions_night(true)
	var p=t.player
	var pos=Vector3(-13.,.65,3.)
	if label=="inn":pos=Vector3(-2.9,.04,-8.45)
	if label=="temple":pos=t.regions.hall.anchor.to_global(Vector3(0,.52,0))
	if label=="bank":pos=Vector3(14,.12,-23)
	p.reset_at(pos)
	p.orbit_yaw=1.862
	p.update_camera()
	if label=="low":
		for id in ["tree","gate"]:
			t.survival.fires.cancel(false)
			t.survival.fires.answer(id,true,2.)
	if t.horror_audio:t.horror_audio.sound.sounded.connect(event)
	var record=AudioEffectRecord.new()
	record.format=AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(0,record)
	record.set_recording_active(true)
	stamp=Time.get_ticks_msec()
	for i in (1870 if label=="inn" else 1150 if label in ["bank","temple"] else 720):
		if label in ["before","street","turn"]:
			if i==18:
				Input.action_press("move_forward")
				Input.action_press("run")
			if i==105:
				Input.action_release("move_forward")
				Input.action_release("run")
			if label=="turn" and i==290:p.orbit_yaw+=PI
		if i%60==0:
			if t.horror_audio:print("  busy=",t.horror_audio.reserved(t)," ",t.horror_audio.sound.active," cd ",t.horror_audio.sound.cooldown," actor ",t.wildlife.events.active," ",t.survival.remaining," ",t.captions.entries.keys())
			print(i," ",p.global_position," ",t.arrived," ",t.exploration.focus," ",t.discovery.last," ",t.arrival_air.birds.night_db," ",t.horror_audio.place if t.horror_audio else "")
		await physics_frame
	record.set_recording_active(false)
	var wav=record.get_recording()
	print("Recorded ",wav.get_length(),"s ",wav.mix_rate," stereo ",wav.stereo)
	var error=wav.save_to_wav(args[1]+"/"+label+".wav")
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	t.queue_free()
	await process_frame
	OS.delay_msec(300)
	quit(error)
