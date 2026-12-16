extends SceneTree
## Companion of scripts/blender/bake_shen_zhao_male.py.
func _initialize():
	var args = OS.get_cmdline_user_args()
	var data = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var lib = load("res://assets/shen-zhao-locomotion-library.res").duplicate(true)
	for clip in ["Walk", "Run"]:
		var source = data[clip]
		var old = lib.get_animation(clip)
		var anim = Animation.new()
		anim.length = source.seconds
		anim.step = anim.length / (source.keys.size() - 1)
		anim.resource_name = clip
		anim.loop_mode = Animation.LOOP_LINEAR
		anim.set_meta("source_action", source.clip)
		anim.set_meta("target_speed_m_s", 1.05 if clip == "Walk" else 2.85)
		for i in old.get_track_count():
			var path = old.track_get_path(i)
			var kind = old.track_get_type(i)
			var key = String(path.get_subname(0))
			if kind == Animation.TYPE_POSITION_3D:
				key += ".pos"
			anim.add_track(kind)
			anim.track_set_path(i, path)
			var prev = Quaternion.IDENTITY
			for j in source.keys.size():
				var t = anim.length * j / (source.keys.size()-1)
				var v = source.keys[j][key]
				if kind == Animation.TYPE_POSITION_3D:
					anim.position_track_insert_key(i,t,Vector3(v[0],v[1],v[2]))
				else:
					var q = Quaternion(v[0],v[1],v[2],v[3]).normalized()
					if prev.dot(q)<0:q = -q
					anim.rotation_track_insert_key(i,t,q)
					prev = q
		lib.remove_animation(clip)
		lib.add_animation(clip,anim)
		print(clip," ",anim.length,"s ",anim.get_track_count()," tracks")
	quit(ResourceSaver.save(lib,args[1]))
