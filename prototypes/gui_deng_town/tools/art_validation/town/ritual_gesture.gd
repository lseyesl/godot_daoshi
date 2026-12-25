extends SceneTree
## Close-up examination of the gameplay rig, at 30 fps, without the paper HUD.
var p
var cam
var sheet
var g
func _initialize():call_deferred("run")

func angle(at:Vector3,aim:Vector3):
	cam.global_position=at
	cam.look_at(aim)
	cam.reset_physics_interpolation()

func hold(n):
	for i in n:await process_frame

func run():
	p=preload("res://scripts/player.gd").new()
	root.add_child(p)
	p.set_physics_process(false)
	p.model.rotation.y=0
	cam=p.camera
	cam.fov=34
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("1b2931")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d3e8ff")
	env.ambient_light_energy=.56
	cam.environment=env
	var sun=DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees=Vector3(-29,-33,0)
	sun.light_color=Color("ffe2c6")
	sun.light_energy=1.08
	var rim=DirectionalLight3D.new()
	root.add_child(rim)
	rim.rotation_degrees=Vector3(-25,140,0)
	rim.light_color=Color("a1cbe6")
	rim.light_energy=1.5
	sheet=preload("res://scripts/interaction/sigil.gd").new()
	root.add_child(sheet)
	sheet.hide()
	g=preload("res://scripts/characters/ritual_gesture.gd").new()
	p.model.skeleton.add_child(g)
	g.setup(p.model,sheet)
	angle(Vector3(-.74,1.51,2.11),Vector3(-.06,1.27,.14))
	var tone=preload("res://scripts/episodes/prologue/bridge_ritual.gd").new()
	var sound=AudioStreamPlayer.new()
	root.add_child(sound)
	sound.stream=tone.tone(false)
	tone.token.free()
	tone.seal.free()
	sound.pitch_scale=1.23
	sound.volume_db=-9.
	await hold(14)
	for i in 2:
		if i==1:angle(Vector3(1.44,1.59,1.12),Vector3(.21,1.39,.23))
		g.begin("bell")
		await hold(10)
		sound.play()
		await hold(52)
	angle(Vector3(-1.37,1.59,1.31),Vector3(0,1.35,.23))
	g.begin("draw")
	paused=true
	sheet.show()
	sheet.change(0)
	await hold(27)
	var path=sheet.GLYPHS[0]
	sheet.start(path[0])
	for i in range(1,path.size()):
		for j in 20:
			if i==3 and j==0:angle(Vector3(-.54,1.45,1.91),Vector3(0,1.31,.19))
			sheet.pen=path[i-1].lerp(path[i],smoothstep(0.,1.,(j+1)*.05))
			sheet.sample(sheet.pen)
			await process_frame
	sheet.finish()
	await hold(13)
	print("Stroke accepted ",sheet.complete," pen error ",g.pen_tip.distance_to(g.ink_point))
	sheet.hide()
	paused=false
	g.finish(true)
	await hold(45)
	p.queue_free()
	sheet.queue_free()
	sound.queue_free()
	quit()
