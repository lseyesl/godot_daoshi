extends SceneTree
## Requires a rendering device for bake_mesh_from_current_skeleton_pose.
const Resident=preload("res://scripts/characters/resident.gd")
var clips=Resident.CLIPS
const PANELS={"scholar":"Jacket","butcher":"Bib","elder":"Shawl",
	"physician":"Tunic","trader":"Vest","embroiderer":"Bodice"}

func _initialize():
	run.call_deferred()

func pose(actor,rig,clip,phase):
	rig.reset_bone_poses()
	actor.perform(clip,0.)
	actor.player.seek(actor.player.current_animation_length*phase,true)
	actor.player.pause()
	rig.force_update_all_bone_transforms()

# Exclude separate headwear, grips and boots by their rest skin.
func loose_indices(part):
	var a=part.mesh.surface_get_arrays(0)
	var ids=PackedInt32Array()
	var region={}
	var indices=a[Mesh.ARRAY_INDEX]
	var pos=a[Mesh.ARRAY_VERTEX]
	for i in indices:
		for j in 4:
			if a[Mesh.ARRAY_WEIGHTS][i*4+j]<=0.:continue
			var bone=part.skin.get_bind_name(a[Mesh.ARRAY_BONES][i*4+j])
			if String(bone)=="pelvis":region[pos[i]]=true
	# Follow the skirt through UV splits to the fully shin-bound hem.
	var changed=true
	while changed:
		changed=false
		for k in range(0,indices.size(),3):
			if not (region.has(pos[indices[k]]) or region.has(pos[indices[k+1]]) or region.has(pos[indices[k+2]])):continue
			for j in 3:
				var point=pos[indices[k+j]]
				if not region.has(point):
					region[point]=true
					changed=true
	for i in indices:
		if region.has(pos[i]):ids.append(i)
	assert(ids.size()%3==0)
	return ids

func run():
	var args=OS.get_cmdline_user_args()
	if args:
		await capture(args[0])
		quit()
		return
	# Development-only dependency. Gallery, captures and game exports need no skills checkout.
	var project_root = ProjectSettings.globalize_path("res://").trim_suffix("/")
	var path = project_root.get_base_dir().get_base_dir().path_join(
		".agents/skills/blender-python-modeling/scripts/gnm_crossings.gd")
	var audit = load(path) if FileAccess.file_exists(path) else null
	if not audit or not audit.can_instantiate():
		push_error("GNM 438ef63 or compatible checkout required at " + path)
		quit(1)
		return
	var failures=0
	for id in PANELS:
		var actor=Resident.new()
		root.add_child(actor)
		actor.setup(id)
		var rig=actor.visual.skeleton
		var panel=actor.model.find_child(PANELS[id],true,false)
		var part=actor.model.find_child("Costume_"+id,true,false)
		var regions=audit.sleeve_regions(actor.driver.face)
		var ids=loose_indices(part) if id in ["scholar","butcher"] else PackedInt32Array()
		assert(ids.size()/3=={"scholar":320,"butcher":356}.get(id,0))
		for clip in clips:
			var peak=Vector4i.ZERO
			var flagged=0
			for frame in 12:
				pose(actor,rig,clip,frame/12.)
				await RenderingServer.frame_post_draw
				var loose=audit.posed_faces(part,rig,ids) if ids.size() else PackedVector3Array()
				var hits=audit.check_pose(rig,actor.driver.face,panel,regions,loose,"pelvis",.132 if id=="scholar" else .109)
				if hits.x or hits.y or hits.w:flagged+=1
				peak=peak.max(hits)
			failures+=flagged
			print(id," ",clip," peak (fitted, loose, waist, sleeve) ",peak," non-waist frames ",flagged,"/12")
		actor.free()
	quit(1 if failures else 0)


func capture(out):
	DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=1.32
	cam.position=Vector3(0,.055,3)
	var stage=preload("res://examples/townsfolk/gallery.tscn").instantiate()
	root.add_child(stage)
	stage.hud.hide()
	stage.set_process(false)
	cam.current=true
	var ix=0
	for a in stage.actors:
		a.visible=a.name in PANELS
		if a.visible:
			a.position.x=(ix-2.5)*.72
			ix+=1
	for clip in clips:
		for a in stage.actors:
			if not a.visible:continue
			var rig=a.visual.skeleton
			pose(a,rig,clip,.25 if clip in ["Run","Turn","Stride"] else .5)
			a.rotation_degrees.y=62 if clip in ["Sit","Run","Bow"] else 0
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(clip+".png"))
