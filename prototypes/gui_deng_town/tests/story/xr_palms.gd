extends SceneTree

var failures=0
func check(ok,label):
	if not ok:
		push_error(label)
		failures+=1

func _initialize():call_deferred("run")

func contact(hand,tool):
	var s=hand.palm
	var g=s.get_child(0)
	var trans=[]
	for i in s.get_bone_count():
		trans.append(tool.global_transform.affine_inverse()*s.global_transform*s.get_bone_global_pose(i)*g.skin.get_bind_pose(i))
	check(g.mesh.get_surface_count()==1,"single skinned draw")
	var a=g.mesh.surface_get_arrays(0)
	check(a[Mesh.ARRAY_INDEX].size()<=2100*3,"triangle budget")
	var cloth_faces=PackedVector3Array()
	var skin_indices=PackedInt32Array()
	var points=PackedVector3Array()
	var gaps=[INF,INF,INF,INF,INF,INF,INF]
	for i in a[Mesh.ARRAY_VERTEX].size():
		var p=Vector3.ZERO
		for j in range(4*i,4*i+4):p+=trans[a[Mesh.ARRAY_BONES][j]]*a[Mesh.ARRAY_VERTEX][i]*a[Mesh.ARRAY_WEIGHTS][j]
		points.append(p)
		if a[Mesh.ARRAY_COLOR][i].a<.5 and absf(p.y)<.052:
			var finger=int((a[Mesh.ARRAY_BONES][4*i]+2)/3)
			gaps[finger]=minf(gaps[finger],Vector2(p.x,p.z).length())
	var indices=a[Mesh.ARRAY_INDEX]
	for i in range(0,indices.size(),3):
		if a[Mesh.ARRAY_COLOR][indices[i]].a>.5:
			for j in 3:cloth_faces.append(points[indices[i+j]])
		else:skin_indices.append_array(indices.slice(i,i+3))
	check(not cloth_faces.is_empty() and not skin_indices.is_empty(),"cloth and palm")
	var sleeve=TriangleMesh.new()
	sleeve.create_from_faces(cloth_faces)
	var crossings=0
	var radius=.0095 if hand.left else .009
	for finger in [1,2,3]:
		check(gaps[finger]<=radius+.0015,"missing contact "+str(finger))
	var worst=0.
	var clearance=INF
	for p in points:
		for piece in tool.get_children():
			if not piece is MeshInstance3D:continue
			var shape=piece.mesh
			var h=(p.y-piece.position.y)/shape.height+.5
			if h>=0 and h<=1:
				worst=maxf(worst,lerpf(shape.bottom_radius,shape.top_radius,h)-Vector2(p.x,p.z).length())
		if not hand.left:
			var from_tip=tool.global_basis*(p+Vector3.UP*.165)
			clearance=minf(clearance,rig_relative_z(hand,from_tip))
	print("digit distances ",gaps," worst tool penetration ",worst," paper clearance ",clearance)
	check(worst<.0005 and clearance>.045,"tool or page intersection")
	var gap=INF
	for i in range(0,skin_indices.size(),3):
		var u=points[skin_indices[i]]
		var v=points[skin_indices[i+1]]
		var w=points[skin_indices[i+2]]
		for edge in [[u,v],[v,w],[w,u]]:
			if not sleeve.intersect_segment(edge[0],edge[1]).is_empty():crossings+=1
			var pair=Geometry3D.get_closest_points_between_segments(Vector3.DOWN*.052,Vector3.UP*.052,edge[0],edge[1])
			gap=minf(gap,pair[0].distance_to(pair[1]))
	print("shaft minimum radius ",gap," sleeve crossings ",crossings)
	check(crossings==0,"forearm crosses sleeve")
	check(gap>=radius-.0001,"shaft intersects hand")

func rig_relative_z(hand,offset):
	# Depth of the skinned point when the nib touches the screen.
	return (hand.controller.get_parent().head.global_basis.inverse()*offset).z

func run():
	var rig=load("res://scripts/runtime/pcvr.gd").new() if not "--baseline" in OS.get_cmdline_user_args() else load("res://addons/xr_system/rig.gd").new()
	root.add_child(rig)
	rig.set_physics_process(false)
	if rig.has_method("release_actions"):
		rig.left_hand=load("res://addons/xr_system/hand.gd").new()
		rig.right_hand=load("res://addons/xr_system/hand.gd").new()
		rig.add_child(rig.left_hand)
		rig.add_child(rig.right_hand)
	rig.start(true)
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-32,23,0)
	root.add_child(light)
	var world=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color.WHITE
	world.environment.ambient_light_energy=.55
	root.add_child(world)
	var props=load("res://scripts/characters/ritual_props.gd").new()
	props.build(rig.hands[0],rig.hands[1])
	props.bell.hide()
	props.brush.hide()
	for i in 10:await process_frame
	var frames=[]
	for i in 65:
		var start=Time.get_ticks_usec()
		for h in rig.mock_trackers:
			h.set_input("grip",float(i%20)/20.)
			h.set_input("trigger",float(i%14)/14.)
		await process_frame
		frames.append(Time.get_ticks_usec()-start)
	frames.sort()
	print("hands draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," frame us p50/p95 ",frames[frames.size()/2]," ",frames[int(frames.size()*.95)])
	if not "--baseline" in OS.get_cmdline_user_args():
		for i in 2:
			var hand=rig.gloves[i]
			var tool=[props.bell,props.brush][i]
			var mesh=hand.palm.get_child(0).mesh
			var data=mesh.surface_get_arrays(0)
			var driven={}
			for k in data[Mesh.ARRAY_BONES].size():
				if data[Mesh.ARRAY_WEIGHTS][k]>.01:driven[data[Mesh.ARRAY_BONES][k]]=true
			check(driven.size()==18,"all fingers, wrist and sleeve joints retained")
			var paint=mesh.surface_get_material(0)
			check(paint is ShaderMaterial and paint.get_shader_parameter("robe") is Texture2D,"original painted atlas")
			hand.hold(true)
			hand.attach_tool(tool)
			tool.show()
			for degrees in (range(-32,33,8) if i==0 else range(18,43,3)):
				var axis=Vector3.RIGHT if i==0 else Vector3.UP
				rig.hands[i].basis=Basis(axis,deg_to_rad(degrees))
				if i==1:
					var nib=tool.to_global(Vector3.DOWN*.165)
					rig.hands[i].global_position+=rig.head.to_global(Vector3(0,0,-.60))-nib
				hand.sleeve()
				contact(hand,tool)
		for i in 4:await process_frame
		for hand in rig.gloves:
			hand.hold(false)
			hand.curl(Vector2.ZERO)
			var flat=hand.palm.get_bone_pose_rotation(5)
			hand.curl(Vector2(1,0))
			check(hand.palm.get_bone_pose_rotation(5).is_equal_approx(flat),"independent index")
			hand.curl(Vector2.ONE)
			check(not hand.palm.get_bone_pose_rotation(5).is_equal_approx(flat),"trigger flex")
	rig.queue_free()
	for i in 2:await process_frame
	quit(failures)
