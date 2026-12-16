extends SceneTree
const Visual = preload("res://addons/character_system/visual.gd")
const MALE = preload("res://assets/shen-zhao-male-actions.res")
const FEMALE = preload("res://assets/shen-zhao-locomotion-library.res")
var failures := 0

func _initialize():call_deferred("run")

func check(ok:bool, why:String):
	if not ok:
		failures += 1
		push_error(why)

func compare_gait(a,b,key):
	var original:Animation = a.animation.get_animation(a.actions[key])
	var varied:Animation = b.animation.get_animation(b.actions[key])
	check(original.length==varied.length and original.loop_mode==varied.loop_mode,"timing")
	var changed := false
	for i in original.get_track_count():
		var path := original.track_get_path(i)
		var role = a.mapping.find_profile_bone_name(path.get_subname(0))
		var upper = String(role).ends_with("Arm") or String(role).ends_with("Shoulder") or role in [&"Spine",&"Chest",&"UpperChest"]
		for j in original.track_get_key_count(i):
			var x = original.track_get_key_value(i,j)
			var y = varied.track_get_key_value(i,j)
			if x == y:continue
			check(upper and key in ["walk","run"] and y is Quaternion,"unexpected change "+str(path))
			changed = true
	check(changed==(key in ["walk","run"]),"variation "+key)

func run():
	var starts := {}
	for id in ["shen_zhao","innkeeper","ferry_worker","temple_keeper","paper_artisan"]:
		var p = load("res://characters/"+id+".tres")
		check(p.library==(FEMALE if id=="paper_artisan" else MALE),id+" library")
		var raw = p.duplicate()
		raw.gait_seed = 0
		var a = Visual.new()
		var b = Visual.new()
		a.profile = raw
		b.profile = p
		root.add_child(a)
		root.add_child(b)
		for key in ["walk","run","jump"]:compare_gait(a,b,key)
		if b.actions.has("appear"):compare_gait(a,b,"appear")
		b.play_action("walk",0.)
		var phase:float = b.animation.current_animation_position/b.animation.current_animation_length
		starts[roundi(phase*1000)] = id
		print(id," ",p.library.resource_path," start=",phase)
		b.play_action("run",0.)
		var running:float = b.animation.current_animation_position/b.animation.current_animation_length
		check(absf(running-fposmod(phase+.05,1.))<.0001,"walk/run transfer")
		b.stop_action()
		b.refresh()
		b.play_action("walk",0.)
		check(absf(phase-b.animation.current_animation_position/b.animation.current_animation_length)<.0001,"repeat")
		b.play_action("walk",0.,1.,true)
		check(b.animation.current_animation_position==0.,"explicit restart")
		a.free()
		b.free()
	check(starts.size()==5,"distinct phases")
	print("Variation failures ",failures)
	quit(int(failures>0))
