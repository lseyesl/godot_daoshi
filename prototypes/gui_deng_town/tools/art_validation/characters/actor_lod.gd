extends SceneTree
## Run the same script against the production source revision and runtime version.
const Resident=preload("res://scripts/characters/resident.gd")
const Visual=preload("res://addons/character_system/visual.gd")
const Face=preload("res://scripts/characters/innkeeper_expressions.gd")
var ids=["ferry-worker","paper-artisan","temple-keeper"]
var citizens=false
var folder:String
var camera:Camera3D
var models=[]
var actors=[]
var stats={}
var levels=[]
var baseline=false

func _initialize():call_deferred("run")

func shot(label:String):
	for i in 3:await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	assert(image.save_png(folder.path_join(label+".png"))==OK)
	stats[label]=[root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)]
	print(label," ",stats[label])

func pose(action,phase):
	for v in models:
		assert(v.play_action(action,0.,1.,true))
		v.animation.seek(phase*v.animation.current_animation_length,true)

func run():
	var args=OS.get_cmdline_user_args()
	folder=args[0]
	baseline="baseline" in args
	citizens="citizens" in args
	if not citizens and not "spirits" in args:ids=["keeper","scholar","elder"]
	if citizens:ids=["physician","butcher","trader","embroiderer"]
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
	camera=Camera3D.new()
	root.add_child(camera)
	camera.environment=env
	camera.fov=49. if citizens else 44.
	camera.position=Vector3(0,.96,3.)
	for i in ids.size():
		var actor
		var v
		if not ids[i] in Resident.IDS:
			actor=Visual.new()
			actor.profile=load("res://characters/"+("innkeeper" if ids[i]=="keeper" else ids[i].replace("-","_"))+".tres")
			root.add_child(actor)
			v=actor
		else:
			actor=Resident.new()
			root.add_child(actor)
			assert(actor.setup(ids[i],null,true))
			actor.driver.set_process(false)
			v=actor.visual
		actor.position.x=(i-(ids.size()-1)*.5)*(1.07 if citizens else (1.26 if ids[0]=="keeper" else 1.23))
		v.set_grounding(false)
		v.animation.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		actors.append(actor)
		models.append(v)
	if not baseline:
		for v in models:
			var detail=v.skin.get_node("Detail")
			detail.prefetch(3.)
		for v in models:
			var detail=v.skin.get_node("Detail")
			while not detail.pending.is_empty():await process_frame
			assert(detail.near.has(0))
	for action in ["idle","walk","run"]:
		pose(action,.33)
		await shot(action)
	for i in models.size():
		var v=models[i]
		var face=v.skin.find_child("InnkeeperFace" if ids[i]=="keeper" else "SpiritFace",true,false)
		var driver=Face.new()
		assert(driver.bind(face))
		pose("idle",.33)
		var head=v.socket_transform("head").origin
		camera.position=head+Vector3(.12,.015,.69)
		camera.look_at(head)
		driver.set_expression("fear",1.,0.)
		driver.speech=.85
		driver.advance(.12)
		await shot(ids[i])
		driver.reset()
		driver.free()
	camera.rotation=Vector3.ZERO
	pose("walk",.33)
	for d in [3,8,15,26]:
		camera.position=Vector3(0,.96,d)
		await shot("range"+str(d))
	if not baseline:
		for v in models:
			var detail=v.skin.get_node("Detail")
			detail.set_process(false)
			# Warm both bundles explicitly for the adjacent-tier cut comparisons.
			detail.prefetch(5.)
		for v in models:
			var detail=v.skin.get_node("Detail")
			while not detail.pending.is_empty():await process_frame
			assert(detail.near.size()==2)
		for n in 3:
			camera.position.z=[5.,11.,20.][n]
			for k in [n,n+1]:
				for v in models:
					var detail=v.skin.get_node("Detail")
					detail.set_process(false)
					detail.select_level([3,8,15,26][k])
					detail.place_item()
				await shot("cut%d-%d"%[n,k])
		for v in models:v.skin.get_node("Detail").set_process(true)
		camera.position.z=3.
		await process_frame
		# Replay an outward and return walk across all three thresholds.
		var path=[]
		for j in 97:path.append(3.+j*.22)
		for j in 97:path.append(3.+(96-j)*.22)
		for j in path.size():
			camera.position.z=path[j]
			for v in models:v.animation.advance(1./30.)
			await RenderingServer.frame_post_draw
			var row=[]
			for v in models:
				var detail=v.skin.get_node("Detail")
				assert(not detail.culled)
				row.append(detail.level)
			levels.append(row)
		for i in ids.size():
			assert(levels[0][i]==0 and levels[-1][i]==0)
			var changes=0
			for j in range(1,levels.size()):
				assert(absi(levels[j][i]-levels[j-1][i])<=1)
				if levels[j][i]!=levels[j-1][i]:changes+=1
			assert(changes==6)
		print("Walk OK ",levels.size())
		var wall=OccluderInstance3D.new()
		wall.occluder=BoxOccluder3D.new()
		wall.occluder.size=Vector3(10,8,.4)
		wall.position=Vector3(0,1,6)
		root.add_child(wall)
		camera.position.z=12.
		root.use_occlusion_culling=true
		for j in 55:await RenderingServer.frame_post_draw
		await shot("blocked")
		var count=0
		for v in models:
			if v.skin.get_node("Detail").culled:count+=1
		assert(count==ids.size() and stats.blocked==[0,0])
		print("Occluded ",count)
		wall.hide()
		for j in 8:await RenderingServer.frame_post_draw
		await shot("reveal")
		for v in models:assert(not v.skin.get_node("Detail").culled)
		wall.free()
	var file=FileAccess.open(folder.path_join("metrics.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"frames":levels,"views":stats},"  "))
	for actor in actors:actor.free()
	quit()
