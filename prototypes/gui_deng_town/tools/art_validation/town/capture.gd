extends SceneTree
## Run with a display, --resolution 1280x800 --script tools/art_validation/capture.gd -- OUTPUT [eyes] [view ...]
const DEBUG_VIEWS=preload("res://addons/art_debugger/views.gd")
const VIEWS = {
	"trailhead": [Vector3(29,2,-13),Vector3(44,4.5,-17.5)],
	"stairs": [Vector3(44,3,-17.5),Vector3(48,9,-36)],
	"planks": [Vector3(58,13,-46),Vector3(66,16,-43)],
	"bend": [Vector3(66,17,-26),Vector3(76,21,-20.5)],
	"pines": [Vector3(83,21,-32),Vector3(89,23,-46)],
	"switchback": [Vector3(96,23,-51),Vector3(92,26,-38)],
	"approach": [Vector3(86,27,-27),Vector3(100,34,-27)],
	"inn": [Vector3(2,0,-3),Vector3(-.1,1.3,-9)],
	"door": [Vector3(3.1,0,-8.55),Vector3(-.1,1.63,-8.5)],
	"desk": [Vector3(-2.33,0,-7.6),Vector3(-3.55,1.6,-11)],
	"quay": [Vector3(2.1,0,-13),Vector3(.1,1.4,-8.5)],
	"bridge": [Vector3(-1,0,-20),Vector3(7,1.2,-23)],
	"threshold": [Vector3(1.48,0,-8.55),Vector3(-2,1.54,-8.5)],
	"roof": [Vector3(2,0,-10.8),Vector3(-1.2,6.3,-8.5)],
	"gate": [Vector3(2.25,.05,25),Vector3(2,2.,19)],
	"market": [Vector3(-1,.5,14.5),Vector3(.1,2,10.7)],
	"bamboo": [Vector3(50,11.5,-44.8),Vector3(78.5,10,-57)],
	"upper": [Vector3(94.5,23,-52.5),Vector3(103.5,24,-57)],
	"farbank": [Vector3(94,23,-52),Vector3(97,25,-65)],
	"stage": [Vector3(-5,0,-35),Vector3(-5,2,-39)],
	"clan": [Vector3(-20,3,-35),Vector3(-24,5,-30)],
	"mortuary": [Vector3(25,.5,-42),Vector3(23,2,-38)],
	"mill": [Vector3(29,.5,2),Vector3(33,2,2)],
	"niche": [Vector3(50,11.5,-44),Vector3(51,12,-41.4)],
	"grave": [Vector3(73.5,19.5,-21.86),Vector3(75.6,18,-25.3)],
	"archive": [Vector3(145,32,-27),Vector3(151.7,35,-27)],
	"ledge": [Vector3(95,23,-51),Vector3(102,24,-49)],
	"ascent": [Vector3(95,30.2,-27),Vector3(106,33.5,-27)],
	"temple": [Vector3(103,32,-27),Vector3(116,34,-27)],
	"court": [Vector3(113,32,-27),Vector3(129,34,-27)],
	"pool": [Vector3(70,7,-57),Vector3(78,8,-57)],
	"lintel": [Vector3(99.4,32,-27),Vector3(101.5,33.8,-27)],
	"courtyard": [Vector3(120,32.10,-27),Vector3(137,34,-27)],
	"drum": [Vector3(121.7,32.08,-27.6),Vector3(120.45,33.05,-31.7)],
	"hall": [Vector3(129,32.1,-26.2),Vector3(138.44,33.8,-27)],
	"altar": [Vector3(135.3,32.53,-27),Vector3(138.44,33.86,-27)],
	"shrine": [Vector3(135.4,32.55,-28),Vector3(138.45,33.74,-27)],
	"west": [Vector3(123.1,32.1,-26.3),Vector3(120.46,33.1,-31.7)],
	"falls": [Vector3(64.5,13,-48.75),Vector3(80,15,-57)]
}
const HOURS={"day":15., "dusk":17.6,"night":0.,"dawn":6.55}
func _initialize():call_deferred("run")

func run():
	var args=Array(OS.get_cmdline_user_args())
	if args.is_empty() or DisplayServer.get_name()=="headless":
		push_error("Expected a display and an output directory")
		quit(1)
		return
	var folder=ProjectSettings.globalize_path(args.pop_front())
	DirAccess.make_dir_recursive_absolute(folder)
	var review := false
	var baseline := ""
	for arg in args.duplicate():
		if arg.begins_with("review="):
			review = true
			baseline = arg.trim_prefix("review=")
			args.erase(arg)
	var eyes=args.has("eyes")
	args.erase("eyes")
	var profile=args.has("profile")
	args.erase("profile")
	if profile:
		root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
		root.size=Vector2i(1920,1080)
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var debug=0
	var full=args.has("four-times")
	args.erase("four-times")
	var pair=args.has("day-night")
	args.erase("day-night")
	var shadow_probe=args.has("probe-shadows")
	args.erase("probe-shadows")
	for arg in args.duplicate():
		if arg.begins_with("debug="):
			var value=arg.trim_prefix("debug=")
			if not value.is_valid_int() or int(value) not in range(DEBUG_VIEWS.NAMES.size()):
				push_error("Expected debug=0..15")
				quit(1)
				return
			debug=int(value)
			args.erase(arg)
		elif not VIEWS.has(arg):
			push_error("Unknown view: "+arg)
			quit(1)
			return
	if debug==11:RenderingServer.set_debug_generate_wireframes(true)
	if debug==13:debug_collisions_hint=true
	if review and (args.is_empty() or debug or not (pair or full)):
		push_error("Review requires explicit views and day-night or four-times")
		quit(1)
		return
	var scene=preload("res://scenes/main.tscn").instantiate()
	scene.capture_mouse=false
	root.add_child(scene)
	for i in 6:await physics_frame
	scene.set_physics_process(false)
	var p=scene.player
	p.playback_enabled=false
	if eyes:p.set_first_person(true)
	for layer in scene.find_children("*","CanvasLayer",true,false):layer.visible=false
	var rows={}
	var checks = preload("res://addons/art_validation/geometry.gd").new()
	if review:
		var slope = scene.hillside
		var land = scene.get_node("Valley")
		var roofs = scene.get_node("Town/Terraces").plots
		checks.record("覆盖","树根 / 岸石 / 屋顶",slope.bank_roots.size()>=12 and slope.bank_samples.size()>500 and roofs.size()>=45,"检查采样集是否完整")
		for point in slope.bank_roots:
			checks.grounded("岸树",point,land.height(point.x,point.z),.27)
		for point in slope.bank_samples:
			checks.seam("瀑布岸石",point,land.height(point.x,point.z))
		checks.footprints(roofs)
		# Four baked regions meet at X=0 and Z=0. Probe each side 2 mm from the join.
		var cliffs := 0
		if land.terrain:
			var space = land.get_world_3d().direct_space_state
			for i in range(-254,255):
				for axis in [Vector2.RIGHT,Vector2.DOWN]:
					var start: Vector2 = axis*i
					var end: Vector2 = start+axis
					var expected := lerpf(land.height(start.x,start.y),land.height(end.x,end.y),.37)
					var center: Vector2 = start+axis*.37
					var margin: Vector2 = axis.orthogonal()*.002
					var a := terrain_hit(space,land.terrain,center-margin)
					var b := terrain_hit(space,land.terrain,center+margin)
					var error := maxf(absf(a-expected),absf(b-expected))
					checks.record("分区边界",str(center),is_finite(a) and is_finite(b) and is_finite(expected) and error<.05,"两侧 %.4f / %.4f m，边线 %.4f m"%[a,b,expected])
			var slopes = land.get_node("Slopes")
			for batch in slopes.get_children():
				if not batch is MultiMeshInstance3D:
					continue
				var multi: MultiMesh = batch.multimesh
				var kind = slopes.meshes.find_key(multi.mesh)
				if kind==null or kind<slopes.CLIFF_START:
					continue
				for j in multi.instance_count:
					var transform: Transform3D = batch.global_transform*multi.get_instance_transform(j)
					cliffs += 1
					for foot in slopes.feet[kind]:
						var base: Vector3 = transform*foot
						checks.seam("山岩 %d"%cliffs,base,land.height(base.x,base.z),.44)
		checks.record("覆盖","Terrain3D",cliffs>0,"分区或山岩采样缺失")
	if debug==7:
		var parts=FileAccess.open(folder.path_join("parts.json"),FileAccess.WRITE)
		if not parts:
			quit(1)
			return
		parts.store_string(JSON.stringify(scene.weather.part_paths,"\t"))
		parts.close()
	if debug>0 and debug<=9:scene.call("set_art_view",debug)
	if debug>=10 and debug!=14:
		var paths=DEBUG_VIEWS.apply(self,scene,debug)
		if debug==15:
			var objects=FileAccess.open(folder.path_join("objects.json"),FileAccess.WRITE)
			if not objects:
				quit(1)
				return
			objects.store_string(JSON.stringify(paths,"\t"))
			objects.close()
	for key in VIEWS:
		if args.size() and not key in args:continue
		var v=VIEWS[key][1]-VIEWS[key][0]
		p.position=VIEWS[key][0]
		p.orbit_yaw=atan2(-v.x,-v.z)
		p.orbit_pitch=atan2(v.y-1.6,Vector2(v.x,v.z).length()) if eyes else asin(v.normalized().y)-.14
		p.model.rotation.y=atan2(v.x,v.z)
		p.velocity=Vector3.ZERO
		for i in 110:p.update_camera()
		# Inspection cameras avoid the river rail and preserve the original shoulder views.
		if not eyes and key in ["roof","threshold"]:
			p.camera.global_position = Vector3(4.2,8.65,-12.9) if key=="roof" else Vector3(2.85,1.68,-8.55)
			p.camera.look_at(VIEWS[key][1])
		var signs={"stage":15,"clan":7,"mortuary":31,"mill":5}
		if eyes:p.hide()
		elif signs.has(key):
			var sign=scene.get_node("Town/Terraces").landmarks[signs[key]]
			var mid=sign.global_position-Vector3.UP*.77
			p.camera.global_position=mid+sign.global_basis.z*(2.66 if key=="clan" else 5.55)
			p.camera.look_at(mid)
			p.hide()
		elif key in ["niche","grave","archive"]:
			var toward=VIEWS[key][1]
			if key=="niche":toward=scene.walk.get_node("HillShrine").global_position
			if key=="grave":toward.y=scene.get_node("Valley").height(toward.x,toward.z)+.7
			p.camera.global_position=VIEWS[key][0]+Vector3.UP*1.65
			p.camera.look_at(toward)
			p.hide()
		elif key=="shrine":
			p.camera.global_position=Vector3(134.7,34.12,-28.36)
			p.camera.look_at(VIEWS[key][1])
			p.hide()
		elif key in ["pool","lintel"]:
			p.camera.global_position=Vector3(66,9,-54) if key=="pool" else Vector3(97.1,33.55,-27)
			p.camera.look_at(VIEWS[key][1])
			p.hide()
		else:p.show()
		for phase in HOURS:
			if phase!="day":
				if debug:continue
				if pair and phase!="night":continue
				if not full and not pair and key!="inn" and not args.is_empty():continue
			scene.clock.hour=HOURS[phase]
			scene.set_apparitions_night(scene.clock.is_night())
			scene.update_hillside_lighting()
			if debug==14:DEBUG_VIEWS.apply(self,scene,debug)
			for i in (8 if profile else 2):await RenderingServer.frame_post_draw
			var id=key+"-"+phase
			var frame=root.get_texture().get_image()
			if frame.save_png(folder.path_join(id+".png"))!=OK:
				quit(1)
				return
			rows[id]={"engine":Engine.get_version_info().string,"renderer":RenderingServer.get_current_rendering_method(),
				"camera":str(p.camera.global_transform),"fov":p.camera.fov,"hour":scene.clock.hour,"debug":debug,
				"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				"visible_draws":root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
				"shadow_draws":root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
				"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}
			rows[id]["adapter"]=RenderingServer.get_video_adapter_name()
			rows[id]["size"]=[frame.get_width(),frame.get_height()]
			if profile:
				var samples=[]
				for j in 30:
					await RenderingServer.frame_post_draw
					samples.append([Performance.get_monitor(Performance.TIME_PROCESS)*1000.,
						RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()),
						RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())])
				rows[id]["process_renderCPU_GPU_ms"]=samples
				rows[id]["texture_bytes"]=Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
			if shadow_probe:
				# Compatibility may report zero in the dedicated shadow counter.
				var light=scene.sky_light
				var enabled=light.shadow_enabled
				light.shadow_enabled=false
				for i in 2:await RenderingServer.frame_post_draw
				rows[id]["without_sun_shadows"]=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
				light.shadow_enabled=enabled
			print(id, " ",rows[id].draw_calls)
	var file=FileAccess.open(folder.path_join("views.json"),FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_string(JSON.stringify(rows,"\t"))
	file.close()
	var passed := not rows.is_empty()
	if review:
		var report = preload("res://addons/art_validation/report.gd").new()
		passed = report.finish(folder,baseline,checks,args.size()*(4 if full else 2))
		print("Review ",passed," ",checks.counts," issues ",report.issues.size())
	if debug==14:
		# Flush diagnostic material overrides before freeing the forest on GLES3.
		for model in scene.hillside.forest._trees:
			model.material_override=null
		await RenderingServer.frame_post_draw
	scene.queue_free()
	await process_frame
	quit(0 if passed else 1)

# get_height() samples the cell, not the continuous surface. Use the actual
# terrain collision on both sides and skip any roofs, roads or props above it.
func terrain_hit(space: PhysicsDirectSpaceState3D, terrain: Node, point: Vector2) -> float:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(point.x,200,point.y),Vector3(point.x,-30,point.y))
	var excluded: Array[RID] = []
	for attempt in 32:
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			break
		if hit.collider==terrain:
			return hit.position.y
		excluded.append(hit.rid)
		ray.exclude = excluded
	return NAN
