extends SceneTree
## Headless, fixed 60 Hz. Compare whole engine ticks, including skeleton modifiers.
const Resident = preload("res://scripts/characters/resident.gd")

func _initialize():
	run.call_deferred()

func run():
	if "--full-sole" in OS.get_cmdline_user_args():Resident.Template.set("compact_sole",false)
	var floor_body = StaticBody3D.new()
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(20,.2,20)
	floor_body.add_child(shape)
	floor_body.position.y = -.1
	root.add_child(floor_body)
	var actors := []
	for id in Resident.IDS:
		var actor = Resident.new()
		root.add_child(actor)
		if not actor.setup(id,null,true):
			quit(1)
			return
		actor.position.x = actors.size()-2.5
		actors.append(actor)
		print(id," sole samples ",actor.visual.metrics.left_sole.samples," / ",actor.visual.metrics.right_sole.samples)
	var costs = {false:[],true:[]}
	for enabled in [false,true,true,false]:
		for a in actors:
			a.position.z = -4.
			a.visual.set_grounding(enabled)
			a.perform("Stride",0.)
			a.player.seek(0.,true)
		var start = Time.get_ticks_usec()
		for i in 150:
			for a in actors:
				a.position.z += a.visual.pace("walk",0.,0.)/60.
			await physics_frame
			var now = Time.get_ticks_usec()
			if i>=30:costs[enabled].append(now-start)
			start = now
		for a in actors:
			var feet = a.visual._feet
			if a.visual.is_physics_processing()!=enabled or feet.active!=enabled or feet.ground.size()!=(2 if enabled else 0) or (not enabled and not feet.locks.is_empty()):
				push_error("Grounding mismatch "+str(a.name))
				quit(1)
				return
	for enabled in costs:
		var t = costs[enabled]
		t.sort()
		print("Six walking, IK ",enabled," tick us median ",t[120]," p90 ",t[216])
	quit()
