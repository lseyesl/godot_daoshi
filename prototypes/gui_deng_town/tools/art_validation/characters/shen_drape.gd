extends SceneTree
## Run with the external GNM crossings library and an output directory.
## Classify by rest position, not helper names, to include the 93-bone baseline.
var audit
var folder
var player
var part
var drape
var detail
var regions=[]
var results={}
var old_swing=0.

func _initialize():run.call_deferred()

func partition():
	regions.clear()
	for s in part.mesh.get_surface_count():
		var a=part.mesh.surface_get_arrays(s)
		var robe=part.mesh.surface_get_material(s).resource_name.begins_with("Blue-grey robe")
		var ids=a[Mesh.ARRAY_INDEX]
		var v=a[Mesh.ARRAY_VERTEX]
		var groups={}
		for i in range(0,ids.size(),3):
			var center=(v[ids[i]]+v[ids[i+1]]+v[ids[i+2]])/3.
			var x=absf(center.x)
			var key=""
			if robe:
				if x>.24 and center.y<1.24:key="sleeve"
				elif center.y<.74:key="hem"
				elif x<.175 and center.y>.75 and center.y<1.38:key="torso"
			elif center.y<.69:key="legs"
			elif center.x<-.09 and center.y>.85 and center.y<.98 and center.z>.07:key="pouch"
			if key.is_empty():continue
			if not groups.has(key):groups[key]=PackedInt32Array()
			for k in 3:groups[key].append(ids[i+k])
		regions.append(groups)

func hits(groups,target,source):
	var mesh=TriangleMesh.new()
	assert(mesh.create_from_faces(groups[target]))
	return audit.crossings(mesh,groups[source]).x

func sample(label,shot=false):
	await RenderingServer.frame_post_draw
	var mesh=part.bake_mesh_from_current_skeleton_pose()
	var groups={}
	for s in regions.size():
		var v=mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		if not drape and regions[s].has("hem"):
			var uv=part.mesh.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV2]
			for i in v.size():
				var u=uv[i]
				var cuff=smoothstep(.18,.29,absf(u.x))*smoothstep(.96,1.01,u.y)*(1.-smoothstep(1.04,1.21,u.y))
				v[i].z+=old_swing*(2.*smoothstep(-.16,.16,u.x)-1.)*((1.-smoothstep(.46,.78,u.y))*.006+cuff*.0025)
		for key in regions[s]:
			if not groups.has(key):groups[key]=PackedVector3Array()
			for i in regions[s][key]:groups[key].append(v[i])
	var counts=[hits(groups,"torso","sleeve"),hits(groups,"legs","hem"),hits(groups,"torso","pouch")]
	var key=str(detail.level)+"_"+label
	if not results.has(key):results[key]=[]
	results[key].append(counts)
	if shot:
		assert(root.get_texture().get_image().save_png(folder.path_join(key+".png"))==OK)

func run():
	var args=OS.get_cmdline_user_args()
	audit=GDScript.new()
	audit.source_code=FileAccess.get_file_as_string(args[0])
	assert(audit.reload()==OK)
	folder=args[1]
	DirAccess.make_dir_recursive_absolute(folder)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("cec5b7")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e6ecff")
	env.ambient_light_energy=.72
	var sun=DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees=Vector3(-35,-28,0)
	sun.light_energy=1.03
	player=load("res://scripts/player.gd").new()
	player.playback_enabled=false
	root.add_child(player)
	player.set_physics_process(false)
	player.set_process(false)
	player.model.set_grounding(false)
	player.model.rotation.y=0.
	player.face.set_process(false)
	player.animation.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var camera=player.camera
	camera.environment=env
	camera.fov=36.
	camera.transform=Transform3D(Basis.IDENTITY,Vector3(0,1.,2.68))
	var rig=player.model.skeleton
	drape=rig.get_node_or_null("ShenDrape")
	part=player.model.skin.find_child("Wardrobe",true,false)
	detail=player.model.skin.get_node("Detail")
	detail.set_process(false)
	for d in [12.,3.]:
		detail.prefetch(d)
		while not detail.pending.is_empty():await process_frame
	var sheet=load("res://scripts/interaction/sigil.gd").new()
	root.add_child(sheet)
	sheet.hide()
	var g=load("res://scripts/characters/ritual_gesture.gd").new()
	rig.add_child(g)
	g.setup(player.model,sheet)
	if drape:rig.move_child(drape,-1)
	for tier in 4:
		detail.select_level([3.,8.,15.,26.][tier])
		assert(detail.level==tier)
		partition()
		for action in ["walk","run","jump","idle"]:
			assert(player.model.play_action(action,0.,1.,true))
			for i in (1 if action=="idle" else 16):
				var phase=i/16.
				player.animation.seek(phase*player.animation.current_animation_length,true)
				old_swing=sin(TAU*phase)*{"walk":.43,"run":1.,"jump":0.,"idle":0.}[action]
				if not drape:player.robe.set_shader_parameter("swing",old_swing)
				for frame in 2:await RenderingServer.frame_post_draw
				await sample(action,i==6 or action=="idle")
		for action in ["bell","draw"]:
			g.begin(action)
			for i in 32:
				if action=="draw":sheet.pen=sheet.GLYPHS[0][0]
				if i%4==3:await sample(action,i==23)
				else:await RenderingServer.frame_post_draw
			g.stop()
		print("Tier ",tier," ",results[str(tier)+"_run"])
	var file=FileAccess.open(folder.path_join("crossings.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(results))
	file.close()
	print("PASS samples ",results.size()," drape ",drape.samples if drape else -1)
	player.free()
	sheet.free()
	quit()
