extends SceneTree
# Exercise production skin weights, including the separate pouch and bell.
# Only homogeneous faces participate. Exclude the continuous armpit/shoulder
# seam, which legitimately shares vertices with the torso.
func _initialize():call_deferred("measure")

func surface(m,s,sk,weights,regions):
	var data=m.mesh.surface_get_arrays(s)
	var verts=data[Mesh.ARRAY_VERTEX]
	var ids=data[Mesh.ARRAY_INDEX]
	var labels=[]
	var base=weights.size()
	for i in verts.size():
		var row=[]
		var label=""
		var largest=0.
		for j in 4:
			var w=data[Mesh.ARRAY_WEIGHTS][4*i+j]
			if w<.00001:continue
			var b=data[Mesh.ARRAY_BONES][4*i+j]
			var idx=sk.find_bone(m.skin.get_bind_name(b))
			if idx<0:idx=m.skin.get_bind_bone(b)
			if w>largest:
				largest=w
				label=String(sk.get_bone_name(idx)).to_lower().replace("_","")
			row.append([idx,w,m.skin.get_bind_pose(b)*verts[i]])
		weights.append(row)
		if label.begins_with("def.") and label.ends_with("arm"):labels.append(-1)
		elif label.begins_with("lefthand"):labels.append(1)
		elif label.begins_with("righthand"):labels.append(2)
		elif label.begins_with("upperarm") or label.begins_with("clavicle"):labels.append(-1)
		elif label.begins_with("forearm") or label.begins_with("hand") or label.begins_with("fingers"):
			labels.append(1 if label.ends_with(".l") else 2)
		else:labels.append(0)
	if ids.is_empty():
		ids=range(verts.size())
	for j in range(0,ids.size(),3):
		var a=ids[j]
		var b=ids[j+1]
		var c=ids[j+2]
		var k=labels[a]
		if k<0 or labels[b]!=k or labels[c]!=k:continue
		regions[k].append_array([base+a,base+b,base+c])

func intersects(points,indices,surface_mesh):
	for j in indices.size():
		var end=j-2 if j%3==2 else j+1
		if surface_mesh.intersect_segment(points[indices[j]],points[indices[end]]):
			return true
	return false

func faces(points,indices):
	var packed=PackedVector3Array()
	for j in indices:packed.append(points[j])
	var mesh=TriangleMesh.new()
	mesh.create_from_faces(packed)
	return mesh

func measure():
	var failures=0
	var args=OS.get_cmdline_user_args()
	var transitions="blend" in args
	var baseline="baseline" in args
	var samples=96 if transitions else (48 if "quick" in args else 120)
	print("Samples per action ",samples," blend ",transitions," baseline ",baseline)
	for id in ["shen_zhao","innkeeper","ferry_worker","temple_keeper","paper_artisan"]:
		var v=preload("res://addons/character_system/visual.gd").new()
		v.profile=load("res://characters/"+id+".tres")
		if baseline:
			v.profile=v.profile.duplicate()
			v.profile.walk_clearance=Vector2.ZERO
			v.profile.run_clearance=Vector2.ZERO
		root.add_child(v)
		v.animation.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var sk=v.skeleton
		var pose=[]
		if v._feet:
			sk.modifier_callback_mode_process=Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
			v._feet.modification_processed.connect(func():
				pose.clear()
				for b in sk.get_bone_count():pose.append(sk.global_transform*sk.get_bone_global_pose(b))
			)
		var weights=[]
		var regions=[[],[],[]]
		for m in sk.find_children("*","MeshInstance3D",true,false):
			for s in m.mesh.get_surface_count():surface(m,s,sk,weights,regions)
		if regions.any(func(r):return r.is_empty()):
			push_error("Missing skin region "+id)
			quit(1)
			return
		for action in ["walk","run"]:
			v.play_action(action,0.,1.,true)
			var frames=[0,0]
			var first=[-1,-1]
			for i in samples:
				if transitions:
					# Twelve entry phases and eight real 60 Hz blend frames each.
					if i%8==0:
						v.play_action(action,0.,1.,true)
						v.animation.seek(floori(i/8.)*v.animation.current_animation_length/12.,true)
						v.play_action("run" if action=="walk" else "walk",.13,1.)
					v.animation.advance(1./60.)
				else:
					v.animation.seek(i*v.animation.current_animation_length/samples,true)
				pose.clear()
				if v._feet:
					sk.advance(1./60.)
					await physics_frame
					if pose.is_empty():
						push_error("No final mesh pose")
						quit(1)
						return
				else:
					for b in sk.get_bone_count():pose.append(sk.global_transform*sk.get_bone_global_pose(b))
				var points=PackedVector3Array()
				for row in weights:
					var pt=Vector3.ZERO
					for f in row:pt+=f[1]*(pose[f[0]]*f[2])
					points.append(pt)
				var body=faces(points,regions[0])
				for side in 2:
					var arm=regions[side+1]
					if intersects(points,arm,body) or intersects(points,regions[0],faces(points,arm)):
						frames[side]+=1
						if first[side]<0:first[side]=i
			print(id," ",action," affected L/R ",frames," first ",first)
			failures+=frames[0]+frames[1]
		v.free()
	print("Intersecting arm samples ",failures)
	quit(int(failures>0 and not baseline))
