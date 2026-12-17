extends SceneTree
## Regression checks for the formal town only. Companion to the image review.
var failures:=0
func check(ok:bool,label:String):
	if not ok:
		push_error(label)
		failures+=1

func _initialize():run.call_deferred()
func run():
	var town=load("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 6: await physics_frame
	town.set_physics_process(false)
	var street=town.get_node("Town/Terraces")
	for id in [7,15,5,31]:
		var plaque=street.landmarks[id]
		var local:Vector3=street.homes[id].to_local(plaque.global_position)
		check(local.z<-.3 and local.y>2.5,"Header clearance %d"%id)
	for route in [3,4,8,9]:
		check(street.waymarks.has(route),"Missing lane marker %d"%route)
	var p=town.player
	p.playback_enabled=false
	p.position=Vector3(-7.,0.,-5.9)
	p.orbit_yaw=PI*.5
	p.orbit_pitch=.036
	for side in [-1.,1.]:
		p.shoulder_target=side
		for i in 110:p.update_camera()
		var forward:Vector3=-p.camera.global_basis.z
		check(forward.y>-.34 and forward.x<-.82,"Lost uphill sightline")
	for key in ["I","D"]:
		check(town.hillside.get_node("Deck"+key).multimesh.mesh.material.uv1_world_triplanar,"Deck projection "+key)
	var bounded=0
	for batch in town.get_node("StaticVisualBatches").get_children():
		if batch.visibility_range_end>0.:
			bounded+=1
			check(batch.visibility_range_end>=34. and batch.visibility_range_end_margin>0.,"Short visibility")
	check(bounded>0,"No bounded static batches")
	print("Town review failures ",failures," bounded static batches ",bounded)
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit(int(failures>0))
