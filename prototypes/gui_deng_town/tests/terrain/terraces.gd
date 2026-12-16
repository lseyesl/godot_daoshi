extends SceneTree
const PLAN = preload("res://terrain/plan.gd")
const FIELD = preload("res://terrain/terraces.gd")
var errors=0
func _initialize():
	call_deferred("run")

func check(valid,what):
	if not valid:
		errors+=1
		push_error(what)

func run():
	var n=preload("res://scenes/main.tscn").instantiate()
	root.add_child(n)
	var p=n.player
	for j in 6:await physics_frame
	for creek in n.get_node("Town/TempleHillside").channels:
		check(creek.cross_section==0,"Brook width must follow bends")
	var plots=n.get_node("Town/Terraces").plots
	check(plots.size()==45,"Occupied plots excluding inn and workshop")
	for i in plots.size():
		var roof=plots[i]
		check(roof[0].distance_to(roof[1])>=4.45,"Compressed house frontage")
		for v in roof:
			var banks=FIELD.banks(v.y)
			check(v.x<banks.x or v.x>banks.y,"Roof across quay")
		for j in i:
			check(Geometry2D.intersect_polygons(roof,plots[j]).is_empty(),"Overlapping roofs %d/%d"%[i,j])
	var ends=FIELD.banks(-22.5)
	check(ends.y-ends.x>9.,"Bridge too narrow")
	for i in range(2,PLAN.ROADS.size()):
		var r=PLAN.ROADS[i]
		var a=r[2][0]
		p.reset_at(Vector3(a[0],FIELD.street(a[0],a[1])+.22,a[1]))
		for j in 20:await physics_frame
		Input.action_press("move_forward")
		Input.action_press("run")
		var passed=true
		for z in r[2]:
			for j in 520:
				var delta=Vector2(z[0]-p.position.x,z[1]-p.position.z)
				if delta.length()<.18:break
				p.orbit_yaw=atan2(-delta.x,-delta.y)
				await physics_frame
				if j==519:
					check(false,"%s stuck %s toward %s"%[r[0],p.position,z])
					passed=false
			if not passed:break
		if passed:print("PASS ",r[0])
		Input.action_release("move_forward")
		Input.action_release("run")
	for pair in [[Vector3(.65,.14,-8.5),Vector2(-2.76,-8.5)],[Vector3(-7.25,.18,3),Vector2(-7.25,-.6)],[Vector3(14,.18,-29),Vector2(11.6,-29)]]:
		p.reset_at(pair[0])
		for j in 15:await physics_frame
		Input.action_press("move_forward")
		for j in 400:
			var diff=pair[1]-Vector2(p.position.x,p.position.z)
			if diff.length()<.12:break
			p.orbit_yaw=atan2(-diff.x,-diff.y)
			await physics_frame
			if j==399:check(false,"Entry blocked at %s"%p.position)
		Input.action_release("move_forward")
	for q in [["ledger",-2.8,-8.45],["letter",-9.,-10.4],["old_lantern",-8.24,-10.98],["hook",3.7,-22.6]]:
		p.reset_at(Vector3(q[1],.14,q[2]))
		for j in 18:await physics_frame
		if q[0]=="ledger":
			var key=InputEventKey.new()
			key.keycode=KEY_Q
			key.pressed=true
			p._unhandled_input(key)
			for j in 42:await physics_frame
			check(p.shoulder<-.93 and p.camera.fov<56.,"Interior shoulder and FOV")
			var rb=InputEventJoypadButton.new()
			rb.button_index=JOY_BUTTON_RIGHT_SHOULDER
			rb.pressed=true
			p._unhandled_input(rb)
			for j in 42:await physics_frame
			check(p.shoulder>.93,"Controller shoulder")
		print(q[0]," ",p.position," ",n.choose_target())
		check(n.choose_target()==q[0],"Missing interaction "+q[0])
		if n.choose_target()==q[0]:n.interact(q[0])
	check(n.ritual_done,"Ritual incomplete")
	check(n.echo_time>=0 and not n.echo_caption.text.is_empty(),"Missing ledger echo")
	for j in 430:await physics_frame
	check(n.echoes==2 and n.echo_caption.text.is_empty(),"Threshold echo timing")
	check(not p.unease and is_equal_approx(n.desk_light.light_energy,1.1),"Echo cleanup")
	n.interact("ledger")
	check(n.echo_time<0,"Duplicate ledger event")
	print("PASS ledger reveal, two steps, light recovery and one-shot guard")
	for shot in [["C",Vector3(50,11.5,-44.8),Vector3(78.5,10,-57)],["D",Vector3(64.5,13,-48.75),Vector3(80,15,-57)],["I",Vector3(94.5,23,-52.5),Vector3(103.5,24,-57)]]:
		p.reset_at(shot[1]+Vector3.UP*.14)
		var v=shot[2]-shot[1]
		p.orbit_yaw=atan2(-v.x,-v.z)
		p.orbit_pitch=asin(v.normalized().y)-.12
		if shot[0]=="D":p.orbit_yaw=-.902;p.orbit_pitch=-.08
		if shot[0]=="I":p.orbit_yaw=-1.337;p.orbit_pitch=-.08
		for j in 25:await physics_frame
		var counts=[]
		for j in [6,3]:
			var seen=0
			for k in 20:
				for col in range(-4,5):
					var dest=n.hillside.field.stream[j-1].lerp(n.hillside.field.stream[j],(k+.5)/20.)+Vector3(0,0,col*.45)
					var ray=PhysicsRayQueryParameters3D.create(p.camera.position,dest)
					if p.camera.is_position_in_frustum(dest) and p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():seen+=1
			counts.append(seen)
		print(shot[0]," ",p.position," ",p.camera.position," ",counts)
		match shot[0]:
			"C":check(counts[0]>10 and counts[0]<120,"Bamboo opening")
			"D":check(counts[0]>=140 and counts[1]>=100,"Pavilion sightlines")
			"I":check(counts[1]>=105,"Upper falls sightline")
	n.set_physics_process(false)
	for night in [true,false]:
		n.clock.hour = 17.999 if night else 5.999
		n.clock.advance(.2)
		n.update_hillside_lighting()
		check(n.clock.is_night()==night and not n.sky.autonomous,"Clock authority")
		check(n.clock.evening_drum.playing==night and n.clock.morning_bell.playing!=night,"Bell/drum handoff")
		for ghost in n.apparitions.get_children():check(ghost.night_active==night,"Ghost phase")
		check(n.innkeeper.night_active==night,"Innkeeper phase")
	if not errors:print("PASS eight lanes, inn, paper shop, dock, ritual, three viewpoints and ghost phases")
	n.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit(1 if errors else 0)
