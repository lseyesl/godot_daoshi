extends SceneTree
## Same-camera inspection of the shipped rigs and materials.
const Player=preload("res://scripts/player.gd")
const Resident=preload("res://scripts/characters/resident.gd")
const MAIN=["shen_zhao","innkeeper","ferry_worker","paper_artisan","temple_keeper"]
var cam:Camera3D
var folder:String
var actors=[]
var metrics={"actors":{},"groups":{}}
const NAMES=["沈照","掌柜","船工","纸扎女匠","守殿人","书生","郎中","屠夫","老妪","商贩","绣娘"]

func _initialize():call_deferred("run")

func run():
	folder=OS.get_cmdline_user_args()[0]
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
	sun.light_color=Color("fff0d9")
	sun.light_energy=1.03
	cam=Camera3D.new()
	root.add_child(cam)
	cam.environment=env
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect=Camera3D.KEEP_WIDTH
	for group in [MAIN,Resident.IDS]:
		var visuals=[]
		var i=0
		var labels=[]
		for id in group:
			var actor
			var v
			if id in MAIN:
				actor=Player.new()
				actor.playback_enabled=false
				actor.character_profile=load("res://characters/"+id+".tres")
				root.add_child(actor)
				actor.model.rotation.y=0.
				v=actor.model
			else:
				actor=Resident.new()
				root.add_child(actor)
				assert(actor.setup(id,null,true))
				v=actor.visual
			actor.position.x=(i-(group.size()-1)*.5)*1.14
			v.set_grounding(false)
			v.animation.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			var label=Label.new()
			root.add_child(label)
			label.text=NAMES[i if group==MAIN else i+5]
			label.add_theme_color_override("font_color",Color("513c30"))
			label.add_theme_font_size_override("font_size",22)
			label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			label.size=Vector2(160,36)
			label.position=Vector2(root.size.x*(.5+actor.position.x/7.05)-80,root.size.y-44)
			labels.append(label)
			actors.append(actor)
			visuals.append(v)
			i+=1
		cam.make_current()
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		cam.size=7.05
		cam.position=Vector3(0,.89,5)
		for action in ["idle","walk","run"]:
			for v in visuals:
				assert(v.play_action(action,0.,1.,true))
				if action!="idle" or not v.settings.freeze_idle:
					v.animation.seek(v.duration(action)*.33,true)
			await shot(("main-" if group==MAIN else "town-")+action)
		if "profile" in OS.get_cmdline_user_args():
			for label in labels:label.hide()
			await measure(group,visuals)
		for actor in actors:actor.free()
		for label in labels:label.free()
		actors.clear()
	if not metrics.groups.is_empty():
		var file=FileAccess.open(folder.path_join("profile.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(metrics,"  "))
	quit()

func shot(label:String):
	for i in 3:await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	assert(img.save_png(folder.path_join(label+".png"))==OK)
	print(label,img.get_size())

# Fixed poses isolate the imported LODs from animation changes. Compare the
# same actors and projection, without the labels or world geometry.
func measure(group:Array,visuals:Array):
	for i in visuals.size():
		var materials={}
		var surfaces=0
		var lod_surfaces=0
		var triangles=0
		var fixed=0
		for part in visuals[i].find_children("*","MeshInstance3D",true,false):
			if not part.is_visible_in_tree() or not part.mesh is ArrayMesh:continue
			var mesh:ArrayMesh=part.mesh
			for j in mesh.get_surface_count():
				surfaces+=1
				materials[part.get_active_material(j)]=true
				var surface=mesh._surfaces[j]
				var n=int(surface.get("index_count",surface.vertex_count))/3
				triangles+=n
				if not surface.get("lods",[]).is_empty():lod_surfaces+=1
				else:fixed+=n
		metrics.actors[group[i]]={"materials":materials.size(),"surfaces":surfaces,
			"lod_surfaces":lod_surfaces,"triangles":triangles,"without_lod":fixed}
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	cam.fov=68.
	for distance in [6,12,24,48]:
		cam.position=Vector3(0,.9,distance)
		var key=("main" if group==MAIN else "town")+str(distance)
		await shot(key)
		metrics.groups[key]=[root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
			root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)]
