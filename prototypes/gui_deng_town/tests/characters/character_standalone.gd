extends SceneTree
const Visual = preload("res://addons/character_system/visual.gd")
const Profile = preload("res://addons/character_system/profile.gd")
func _initialize():call_deferred("run")

func run():
	var p := Profile.new()
	p.bone_map = BoneMap.new()
	p.bone_map.profile = SkeletonProfileHumanoid.new()
	p.bone_map.set_skeleton_bone_name("Head","Crown")
	p.model_scene = PackedScene.new()
	var rig := Skeleton3D.new()
	rig.name = "Rig"
	rig.add_bone("Crown")
	rig.set_bone_rest(0,Transform3D(Basis.IDENTITY,Vector3.UP))
	rig.reset_bone_poses()
	if p.model_scene.pack(rig)!=OK:return fail("pack model")
	rig.free()
	var v := Visual.new()
	v.profile = p
	root.add_child(v)
	if not v.active or v.socket_index("head")!=0 or v.play_action("walk"):return fail("custom map / fallback")
	var scene := PackedScene.new()
	var path := "user://visual_probe.tscn"
	if scene.pack(v)!=OK or ResourceSaver.save(scene,path)!=OK:return fail("save visual")
	v.free()
	var copy = ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
	root.add_child(copy)
	copy.refresh()
	if copy.get_child_count(true)!=1 or copy.socket_index("head")!=0:return fail("reopen")
	copy.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS standalone BoneMap, missing animation fallback, save/reopen and rebuild")
	quit()
func fail(reason:String):
	push_error(reason)
	quit(1)
