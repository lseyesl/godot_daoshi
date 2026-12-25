extends "res://tools/art_validation/architecture/stage_visibility.gd"
const CharacterVisual=preload("res://addons/character_system/visual.gd")
func run():
	var args=OS.get_cmdline_user_args()
	var folder=args[0]
	var version=args[1]
	var previous_scale=Engine.time_scale
	var scene=await prepare_scene(args)
	var p=scene.player
	var rows={}
	var views={
		"north":[Vector3(-15.36,2.04,-34.42),Vector3(-16.83,.93,-32.89)],
		"delivery":[Vector3(-9.8,1.56,-17.36),Vector3(-10.28,.46,-19.35)],
		"east":[Vector3(14.,1.65,-18.24),Vector3(16.,1.14,-18.25)],
		"entry":[Vector3(.12,2.38,13.08),Vector3(.13,2.14,11.46)],
		"lamp":[Vector3(14.54,1.88,-17.17),Vector3(15.9,2.56,-17.46)],
		"south":[Vector3(-10.55,2.72,-46.72),Vector3(-10.55,1.73,-37.5)]
	}
	if "walk" in args:
		views.clear()
		for i in 25:
			var eye=Vector3(-12.86,1.75,-16.06).lerp(Vector3(-7.15,1.57,-18.94),i/24.)
			views["step%02d"%i]=[eye,eye+Vector3(-.81,-1.14,-1.6)]
	else:
		for key in views.keys():views[key+"_night"]=views[key]
	for key in views:
		var eye=views[key][0]
		p.position=eye-Vector3.UP*1.6
		scene.dwellings.advance(scene)
		for i in 110:p.update_camera()
		p.camera.global_position=eye
		p.camera.look_at(views[key][1])
		scene.visual_budget.update(eye)
		scene.clock.hour=0. if key.ends_with("night") else 14.
		scene.set_apparitions_night(scene.clock.is_night())
		scene.update_hillside_lighting()
		for i in (1 if "walk" in args and key!="step00" else 3):await draw()
		rows[key]=record(p.camera,folder+"/"+version+"-"+key)
	if "cast" in args and not "walk" in args:
		# South-night is the last view. Keep the camera, time and scenery fixed.
		for actor in scene.find_children("*","Node3D",true,false):
			if actor is CharacterVisual and actor.is_visible_in_tree():
				actor.hide()
				for i in 3:await draw()
				var label="without_"+str(actor.get_path())
				rows[label]=record(p.camera,"")
				print(label," ",rows[label].slice(1))
				actor.show()
	FileAccess.open(folder+"/"+version+".json",FileAccess.WRITE).store_string(JSON.stringify(rows,"  "))
	Engine.time_scale=previous_scale
	scene.queue_free()
	await process_frame
	quit()
