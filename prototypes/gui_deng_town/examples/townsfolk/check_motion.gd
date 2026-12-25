extends SceneTree
const Resident=preload("res://scripts/characters/resident.gd")
## Deterministic sampling of imported actions, including coupled face motion.
func _initialize():
	run.call_deferred()

func run():
	var stage = preload("gallery.tscn").instantiate()
	root.add_child(stage)
	stage.set_process(false)
	stage.hud.hide()
	# All six galleries may request both levels during the same frame.
	for actor in stage.actors:
		var detail=actor.model.get_node("Detail")
		detail.prefetch(3.)
	for actor in stage.actors:
		var detail=actor.model.get_node("Detail")
		while not detail.pending.is_empty():await process_frame
		assert(detail.near.size()==2)
		detail.select_level(3.)
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() else ""
	if out: DirAccess.make_dir_recursive_absolute(out)
	for actor in stage.actors:
		actor.driver.set_process(false)
		actor.driver.auto_blink = false
		var rig: Skeleton3D = actor.visual.skeleton
		assert(rig.get_bone_count()==(101 if actor.name in ["elder","embroiderer"] else 100 if actor.name in ["scholar","trader"] else 99))
		for bone in ["Sleeve.L","Sleeve.R","Hem.L","Hem.R"]:
			assert(rig.find_bone(bone)>=0)
		for clip in Resident.CLIPS:
			var action: Animation = actor.player.get_animation(clip)
			assert(action.length>=1. and action.loop_mode==Animation.LOOP_LINEAR)
			var moved := {}
			var cloth := {}
			for i in action.get_track_count():
				var path := String(action.track_get_path(i))
				assert(not "blend_shapes" in path)
				if action.track_get_type(i)!=Animation.TYPE_ROTATION_3D: continue
				var start: Quaternion = action.track_get_key_value(i,0)
				var end: Quaternion = action.track_get_key_value(i,action.track_get_key_count(i)-1)
				assert(start.angle_to(end)<.003)
				for j in action.track_get_key_count(i):
					var angle=start.angle_to(action.track_get_key_value(i,j))
					if angle>.004:cloth[path.get_slice(":",1)]=true
					if angle>.1:
						moved[path.get_slice(":",1)]=true
			if clip=="Trade":assert(moved.has("forearm.L") or moved.has("forearm.R"))
			if clip in ["Stride","Run"]:
				for bone in ["Sleeve.L","Sleeve.R","Hem.L","Hem.R"]:assert(cloth.has(bone))
			if clip=="Sit" and rig.find_bone("Sash")>=0:assert(moved.has("Sash"))
			if clip=="Stride": assert(moved.has("thigh.L") and moved.has("thigh.R"))
			print(actor.name," ",clip," ",action.length,"s  ",moved.keys())
	for clip in ["Trade","Stride"]:
		var frames := 72 if clip=="Trade" else 32
		for i in frames:
			var phase:=float(i)/frames
			for actor in stage.actors:
				var player: AnimationPlayer = actor.player
				if not i: actor.perform(clip,0.)
				player.seek(player.current_animation_length*phase,true)
				player.pause()
				actor.rotation_degrees.y = 0. if clip=="Trade" else 58.
				if i==frames/3: actor.driver.blink()
				actor.driver.speech=.27+.2*sin(phase*TAU*9.)
				actor.driver.advance(1./16.)
				assert(actor.driver.face.get_blend_shape_value(actor.driver.channels.jaw_drop)>0.)
			if out:
				await RenderingServer.frame_post_draw
				assert(root.get_texture().get_image().save_png(out.path_join("%s%03d.png"%[clip,i]))==OK)
	print("PASS 6 residents, 42 loops, speech and blink")
	quit()
