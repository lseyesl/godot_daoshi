extends SceneTree
## Run this same script from each revision's imported project.
var folder:String
var player
var camera:Camera3D
var detail
var stats={}
var frames=[]

func _initialize():run.call_deferred()

func shot(key:String):
	for i in 3:await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(folder.path_join(key+".png"))==OK)
	stats[key]=[root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)]
	print(key," ",stats[key])

func pose(action,phase):
	assert(player.model.play_action(action,0.,1.,true))
	player.animation.seek(phase*player.animation.current_animation_length,true)

func run():
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("c9c0b1")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e6ecff")
	env.ambient_light_energy=.72
	var sun=DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees=Vector3(-35,-28,0)
	sun.light_color=Color("fff0d9")
	sun.light_energy=1.03
	player=load("res://scripts/player.gd").new()
	player.playback_enabled=false
	root.add_child(player)
	player.set_physics_process(false)
	player.set_process(false)
	player.model.set_grounding(false)
	player.face.set_process(false)
	player.animation.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.model.rotation.y=0.
	camera=player.camera
	camera.environment=env
	camera.fov=40.
	camera.transform=Transform3D(Basis.IDENTITY,Vector3(0,.94,3))
	assert(player.robe and player.face.channels.size()==24)
	detail=player.model.skin.get_node_or_null("Detail")
	if detail:
		detail.prefetch(3.)
		while not detail.pending.is_empty():await process_frame
		assert(detail.near.has(0))
	for action in ["idle","walk","run","jump"]:
		pose(action,.37)
		await shot(action)
	player.model.rotation.y=PI
	pose("walk",.37)
	await shot("back")
	player.model.rotation.y=.7
	await shot("side")
	player.model.rotation.y=0.
	pose("idle",.37)
	var head=player.model.socket_transform("head").origin
	camera.position=head+Vector3(.11,.015,.69)
	camera.look_at(head)
	await shot("head")
	var flame=load("res://scripts/runtime/fire_appearance.gd").new()
	flame.bind(player.model)
	flame.advance(0,3.)
	await shot("ash")
	flame.advance(3,3.)
	player.face.set_expression("fear",1.,0.)
	player.face.speech=.85
	player.face.advance(.12)
	await shot("fear")
	player.face.reset()
	pose("walk",.37)
	camera.rotation=Vector3.ZERO
	for d in [3,8,15,26]:
		camera.position=Vector3(0,.94,d)
		if detail:
			detail.prefetch(d)
			while not detail.pending.is_empty():await process_frame
		await shot("range"+str(d))
	if detail:
		detail.set_process(false)
		detail.prefetch(5.)
		while not detail.pending.is_empty():await process_frame
		for i in 3:
			camera.position.z=[5.,11.,20.][i]
			for level in [i,i+1]:
				detail.select_level([3,8,15,26][level])
				assert(detail.level==level)
				await shot("cut%d-%d"%[i,level])
		camera.position.z=3.
		detail.set_process(true)
		var changes=0
		for i in 194:
			camera.position.z=3.+mini(i,193-i)*.22
			player.animation.advance(1./30.)
			await RenderingServer.frame_post_draw
			assert(not detail.culled and player.animation.callback_mode_process==AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL)
			if frames and frames[-1]!=detail.level:
				assert(absi(frames[-1]-detail.level)==1)
				changes+=1
			frames.append(detail.level)
		assert(changes==6 and frames.front()==0 and frames.back()==0)
		print("Walk ",frames.size()," transitions ",changes)
	var out=FileAccess.open(folder.path_join("view.json"),FileAccess.WRITE)
	out.store_string(JSON.stringify({"frames":frames,"stats":stats}))
	player.free()
	quit()
