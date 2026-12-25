extends "res://tools/art_validation/town/capture.gd"
## Deterministic camera replay. Sample both shots at 6 fps, then encode separately.
const PLAN=preload("res://terrain/plan.gd")
const COUNT=24

func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or DisplayServer.get_name()=="headless":
		push_error("Expected a display and output directory")
		quit(1)
		return
	var folder=ProjectSettings.globalize_path(args[0])
	DirAccess.make_dir_recursive_absolute(folder)
	var scene=preload("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	for i in 6:await physics_frame
	scene.set_physics_process(false)
	scene.clock.hour=0.
	scene.set_apparitions_night(true)
	var p=scene.player
	p.playback_enabled=false
	p.animation.play("Walk")
	p.animation.pause()
	for layer in scene.find_children("*","CanvasLayer",true,false):layer.visible=false
	var rows={}
	for shot in ["bridge","steps"]:
		for i in COUNT:
			var t=float(i)/(COUNT-1)
			if shot=="bridge":
				p.position=Vector3(4.+7.*t,0,-22.5)
				p.model.rotation.y=PI*.5
				p.orbit_yaw=-PI*.5+PI*smoothstep(.25,1.,t)
				p.orbit_pitch=-.14
			else:
				var a=Vector3(PLAN.TRAIL[3][0],PLAN.TRAIL[3][1],PLAN.TRAIL[3][2])
				var b=Vector3(PLAN.TRAIL[4][0],PLAN.TRAIL[4][1],PLAN.TRAIL[4][2])
				p.position=a.lerp(b,.38+.4*t)
				p.orbit_yaw=atan2(a.x-b.x,a.z-b.z)
				p.model.rotation.y=p.orbit_yaw+PI
				p.orbit_pitch=.075
			# The bridge arches almost a metre above its abutments. Follow walkable collision.
			var ray=PhysicsRayQueryParameters3D.create(p.position+Vector3.UP*1.4,p.position-Vector3.UP,1,[p.get_rid()])
			var hit=p.get_world_3d().direct_space_state.intersect_ray(ray)
			if hit.is_empty() or hit.normal.y<.65:
				push_error("No floor at %s %d"%[shot,i])
				quit(1)
				return
			p.position.y=hit.position.y
			p.animation.seek(fmod(i/6.,p.animation.current_animation_length),true)
			for j in (110 if not i else 10):p.update_camera()
			scene.update_hillside_lighting()
			for j in (3 if not i else 1):await RenderingServer.frame_post_draw
			var key="%s-%03d"%[shot,i]
			if root.get_texture().get_image().save_png(folder.path_join(key+".png"))!=OK:
				quit(1)
				return
			rows[key]={"camera":str(p.camera.global_transform),"fov":p.camera.fov,"hour":scene.clock.hour,"debug":0,
				"engine":Engine.get_version_info().string,"renderer":RenderingServer.get_current_rendering_method(),
				"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}
		print("Captured ",shot)
	var file=FileAccess.open(folder.path_join("views.json"),FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_string(JSON.stringify(rows,"\t"))
	file.close()
	scene.queue_free()
	await process_frame
	quit()
