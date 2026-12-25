extends SceneTree
## Capture the real third-person camera. Keep the clock, mist and lantern phase fixed.
var VIEWS=preload("res://tools/art_validation/town/capture.gd").VIEWS.duplicate()
func _initialize(): run.call_deferred()

func run():
	var args=OS.get_cmdline_user_args()
	if args.is_empty():
		quit(1)
		return
	var folder=args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var scene=load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	for i in 6: await physics_frame
	scene.set_physics_process(false)
	var p=scene.player
	p.playback_enabled=false
	for layer in scene.find_children("*","CanvasLayer",true,false): layer.visible=false
	if scene.tree_lod:scene.tree_lod.set_process(false)
	scene.sky.frozen=true
	scene.sky.reset_phase()
	scene.ambience_driver.elapsed=4.2
	for bank in scene.ambience_driver.banks:
		bank.frozen=true
		bank.phase=4.2
	var rows={}
	VIEWS["ferry"]=[Vector3(11,0,-25),Vector3(11,1.6,-30)]
	VIEWS["paper"]=[Vector3(-7.3,0,-5.9),Vector3(-7.25,1.6,-1.45)]
	VIEWS["alley"]=[Vector3(-7,0,-5.9),Vector3(-16,1.6,-5.9)]
	VIEWS["dock"]=[Vector3(10,0,-30),Vector3(6,1.3,-34)]
	for spec in [["pass",-2.25,104,-3,94],["bend",-9.75,68,-6,56],["back",-13,3,-12,-4],["high",-23,6,-30,1],["well",-30,-22,-33,-31],["north",-9,-36,-2,-34],["east",14,-29,20,-34],["water",23,-7,30,-5],["end",-28,-9,-22,-8],["dye",24,-26,19,-28],["creek",36.5,-15,44,-17.5]]:
		var at=Vector3(spec[1],10,spec[2])
		var hit=p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at,at-Vector3.UP*16,1,[p.get_rid()]))
		if hit.is_empty():continue
		at.y=hit.position.y
		print("GROUND ",spec[0]," ",at," ",hit.collider.get_path())
		VIEWS[spec[0]]=[at,Vector3(spec[3],at.y+1.46,spec[4])]
	var keys="gate market inn desk paper alley bridge dock stage mortuary mill bamboo niche falls upper farbank grave ascent temple court drum hall altar archive pass bend back high well north east water end dye creek shop inside3 inside11 clanentry inside7 inside15".split(" ")
	VIEWS["shop"]=[Vector3(-7.25,0,2.3),Vector3(-7.25,.52,-1.45)]
	for lot in [3,11,7,15,31,5,13,40]:
		var h=scene.dwellings.homes[lot]
		VIEWS["inside"+str(lot)]=[h.to_global(Vector3(h.entry,.18,1.15)),h.to_global(Vector3(h.entry+.76,.29,3))]
		if lot==7: VIEWS["clanentry"]=[h.to_global(Vector3(h.entry,.05,-1.8)),h.to_global(Vector3(h.entry,.66,2))]
		if lot in [7,15,31,5]:
			for side in [-1,0,1]:
				var label="sign%d_%d"%[lot,side]
				VIEWS[label]=[h.to_global(Vector3(h.entry+side*1.6,.1,-1.7)),h.to_global(Vector3(h.entry,1.8,0))]
				if "signs" in args:keys.append(label)
	if args.size()>1 and args[1]!="signs": keys=args.slice(1)
	scene.dwellings.resources[scene.dwellings.ROOM]=load(scene.dwellings.ROOM)
	print("Lane markers ",scene.get_node("Town/Terraces").waymarks)
	var opened=false
	for sample in keys:
		var key=sample.trim_prefix("rain_")
		scene.sky.rain=1. if sample.begins_with("rain_") else 0.
		scene.ambience_driver.water=scene.sky.rain
		if key.begins_with("inside") and not opened:
			for lot in [3,11,7,15,5,31,13,40]:scene.dwellings.homes[lot].set_open(true,true)
			opened=true
			await physics_frame
			await physics_frame
		var v=VIEWS[key][1]-VIEWS[key][0]
		p.position=VIEWS[key][0]
		p.orbit_yaw=atan2(-v.x,-v.z)
		p.orbit_pitch=asin(v.normalized().y)-.14
		p.model.rotation.y=atan2(v.x,v.z)
		p.velocity=Vector3.ZERO
		if opened or key=="shop":scene.dwellings.advance(scene)
		for i in 110: p.update_camera()
		# Teleporting through many cells can outrun the normal 160 ms LOD poll.
		# Update once per viewpoint and keep its geometry fixed for both exposures.
		if scene.tree_lod:scene.tree_lod.update_view(p.camera.global_position)
		for period in ["day","night"]:
			scene.clock.hour=12. if period=="day" else 0.
			scene.set_apparitions_night(scene.clock.is_night())
			scene.update_hillside_lighting()
			await RenderingServer.frame_post_draw
			var id=sample+"-"+period
			if root.get_texture().get_image().save_png(folder.path_join(id+".png"))!=OK:
				quit(1)
				return
			rows[id]=[str(p.camera.global_transform),p.camera.fov,scene.clock.hour,scene.sky.effective_rain,scene.sky.atmosphere.tonemap_exposure,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),str(p.position),p.orbit_yaw,p.orbit_pitch,scene.ambience_driver.elapsed,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
			print(id," ",rows[id])
	FileAccess.open(folder.path_join("views.json"),FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	quit()
