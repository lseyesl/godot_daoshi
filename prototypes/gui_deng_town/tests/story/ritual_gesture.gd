extends SceneTree
var errors:=0
func _initialize():call_deferred("run")
func check(value,label):
	if not value:
		errors+=1
		push_error(label)
func hold(n):
	for i in n:await process_frame

func run():
	var t=load("res://scenes/main.tscn").instantiate()
	t.capture_mouse=false
	root.add_child(t)
	await hold(20)
	var a=t.survival.skills
	var p=t.player
	var g=a.gesture
	g.modification_processed.connect(contact.bind(g))
	var model=p.model
	var s=model.skeleton
	check(s.get_bone_count()==103 and g.fingers.groups.left.size()==15 and g.fingers.groups.right.size()==15,"grip joints")
	check(model.skin.find_child("SpiritFace",true,false).skin.get_bind_count()==103,"instance skin")
	var original=model.active.model_scene.instantiate()
	check(original.find_child("SpiritFace",true,false).skin.get_bind_count()==103,"source skin")
	original.free()
	var start=p.global_position
	check(a.ring(t),"bell input")
	await hold(24)
	check(g.updates>0 and g.weight>.99 and g.bell.visible and not g.fingers.belt.visible,"ring")
	check(g.bell.global_position.distance_to(model.to_global(g.bell_grip))<.001,"grip")
	await hold(65)
	check(not g.active and not g.bell.visible and g.fingers.belt.visible,"release")
	var sheet=a.page
	var peak=0.
	for kind in 3:
		sheet.open(false)
		sheet.change(kind)
		var path=sheet.GLYPHS[kind]
		sheet.start(path[0])
		var previous=g.updates
		await hold(25)
		check(g.updates>previous and g.weight>.99,"paused IK")
		var size=g.paper.get_child(0).mesh.size*(model.global_basis.inverse()*g.paper.global_basis).get_scale()/g.span
		check(absf(size.x-.119)<.001 and absf(size.y-.228)<.001,"handheld paper size")
		for q in path:
			sheet.pen=q
			sheet.sample(q)
			await hold(2)
			var mark=model.to_local(g.paper.to_global(g.uv(q)))
			check(g.pen_tip.distance_to(mark)<.002,"nib on rendered stroke")
			var error=g.pen_tip.distance_to(g.ink_point)
			peak=maxf(peak,error)
			check(error<.002 and g.pen_tip.is_finite(),"nib "+str(error))
		sheet.finish()
		check(sheet.complete,"valid")
		sheet.close(kind==2)
		await hold(63)
		check(not g.active and not g.paper.visible and not g.brush.visible,"paper cleanup")
	check(start.distance_to(p.global_position)<.05,"stationary")
	check(a.ring(t),"moving ring")
	Input.action_press("move_forward")
	await hold(30)
	check(g.active and model.current=="walk" and start.distance_to(p.global_position)>.2,"walk blend")
	Input.action_release("move_forward")
	a.clear()
	check(not g.active,"clear")
	print("Contact samples ",samples," worst penetration ",worst)
	check(samples.size()==2 and worst<.002,"grip contact")
	check(p.switch_profile(load("res://characters/ferry_worker.tres")),"swap")
	check(a.gesture.fingers.groups.is_empty(),"foreign skin unchanged")
	check(p.switch_profile(load("res://characters/shen_zhao.tres")),"restore")
	check(model.skeleton.get_bone_count()==103,"rebind")
	print("Gestures failures ",errors," max nib error ",peak)
	t.queue_free()
	await hold(5)
	OS.delay_msec(350)
	quit(int(errors>0))

# Measure actual skin, independently of the analytic target. Only the straight
# grip section is cylindrical. The flared mouth and nib have different radii.
var samples:={}
var worst:=0.
func contact(g):
	if g.weight<.999 or g.phase not in ["bell","draw"]:return
	if samples.get(g.phase,0)>10:return
	var ringing=g.phase=="bell"
	var prop=g.bell if ringing else g.brush
	if not prop.visible:return
	var geom=g.visual.skin.find_child("SpiritFace",true,false)
	var skin=geom.skin
	var arrays=geom.mesh.surface_get_arrays(1)
	var transforms=[]
	var included=[]
	var s=g.visual.skeleton
	for i in skin.get_bind_count():
		var key=skin.get_bind_name(i)
		var bone=s.find_bone(key)
		included.append(bone==g.visual.socket_index("left_hand" if ringing else "right_hand") or key.begins_with("left_hand_" if ringing else "right_hand_"))
		transforms.append(prop.global_transform.affine_inverse()*s.global_transform*s.get_bone_global_pose(bone)*skin.get_bind_pose(i))
	var gap=INF
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		var k=i*4
		if not included[arrays[Mesh.ARRAY_BONES][k]]:continue
		var pos=Vector3.ZERO
		for j in 4:
			pos+=transforms[arrays[Mesh.ARRAY_BONES][k+j]]*arrays[Mesh.ARRAY_VERTEX][i]*arrays[Mesh.ARRAY_WEIGHTS][k+j]
		if absf(pos.y)<.052:gap=minf(gap,Vector2(pos.x,pos.z).length())
	check(gap<.016,"detached "+g.phase)
	worst=maxf(worst,(.0095 if ringing else .009)-gap)
	samples[g.phase]=samples.get(g.phase,0)+1
