extends SceneTree
func _initialize():call_deferred("go")
func go():
	var profile=load("res://characters/shen_zhao.tres")
	var lib=profile.library
	var old=load("res://assets/shen-zhao-locomotion-library.res")
	var motion=preload("res://addons/character_system/motion.gd").new()
	var failed=false
	if lib==old or lib.get_animation("Jump").length!=old.get_animation("Jump").length:failed=true
	var model=profile.model_scene.instantiate()
	root.add_child(model)
	var anim=model.find_children("*","AnimationPlayer")[0]
	anim.remove_animation_library("")
	anim.add_animation_library("",lib)
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var sk=model.find_children("*","Skeleton3D")[0]
	var shoes=[model.find_child("Shoe0",true,false),model.find_child("Shoe1",true,false)]
	# Evaluate weighted vertices of each boot, including toe flexion.
	var boots=[]
	for m in shoes:
		var s=0
		var arr=m.mesh.surface_get_arrays(s)
		var verts=arr[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			if verts[i].y>.12:continue
			var vs=[]
			for j in 4:
				var w=arr[Mesh.ARRAY_WEIGHTS][4*i+j]
				if w<.0001:continue
				var b=arr[Mesh.ARRAY_BONES][4*i+j]
				var idx=sk.find_bone(m.skin.get_bind_name(b))
				if idx<0:idx=m.skin.get_bind_bone(b)
				vs.append([idx,w,m.skin.get_bind_pose(b)*verts[i]])
			boots.append([int(verts[i].x<0),vs])
	for name in ["Walk","Run"]:
		var action=name.to_lower()
		var clip=lib.get_animation(name)
		var travel=motion.speed[action]*clip.length
		var peak=0.
		var drift=0.
		var floor_gap=0.
		var points=[[],[]]
		if clip.loop_mode!=Animation.LOOP_LINEAR:failed=true
		for track in clip.get_track_count():
			var first=clip.track_get_key_value(track,0)
			var last=clip.track_get_key_value(track,clip.track_get_key_count(track)-1)
			if not first.is_equal_approx(last):failed=true
		anim.play(name)
		for j in 121:
			anim.seek(j*anim.current_animation_length/120.,true)
			var bones=[]
			for k in sk.get_bone_count():bones.append(sk.get_bone_global_pose(k))
			var low=[10.,10.]
			for v in boots:
				var pt=Vector3.ZERO
				for f in v[1]:pt+=f[1]*(bones[f[0]]*f[2])
				low[v[0]]=minf(low[v[0]],pt.y)
			var gap=minf(low[0],low[1])
			peak=maxf(peak,gap)
			if gap<-.002:failed=true
			for side in 2:
				var t=fposmod(j/120.-motion.contacts[action][side]+.000001,1.)
				if t>motion.stance[action]:continue
				var ankle=bones[sk.find_bone(["Foot.L","Foot.R"][side])].origin
				points[side].append(ankle.z+t*travel)
				floor_gap=maxf(floor_gap,absf(low[side]))
		for series in points:
			if series.is_empty():failed=true
			else:drift=maxf(drift,series.max()-series.min())
		print(name," ",clip.get_meta("source_action","?")," cycle_s=",clip.length," max_stance_gap_mm=",floor_gap*1000," stance_ankle_drift_mm=",drift*1000," peak_clearance_mm=",peak*1000)
		if drift>.006 or floor_gap>.01:failed=true
		if name=="Walk" and peak>.01:failed=true
		if name=="Run" and peak<.03:failed=true
	print("Male gait ","FAIL" if failed else "PASS")
	quit(int(failed))
