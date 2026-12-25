extends SceneTree
const Anchor=preload("res://addons/story_runtime/anchor.gd")
const Index=preload("res://addons/story_runtime/anchors.gd")
func _initialize():call_deferred("run")
func run():
	var scene:=PackedScene.new()
	var parent:=Node3D.new()
	parent.position=Vector3(8,0,2)
	var node:=Anchor.new()
	node.anchor_id="test"
	node.position=Vector3(1,0,1)
	parent.add_child(node)
	node.owner=parent
	var file:="user://anchor_test_%s.tscn"%OS.get_process_id()
	var ok:=scene.pack(parent)==OK and ResourceSaver.save(scene,file)==OK
	parent.free()
	for i in 2:
		var copy=ResourceLoader.load(file,"",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
		root.add_child(copy)
		var index:=Index.new()
		index.scan(copy)
		ok=ok and index.require(["test"]) and index.point("test")==Vector3(9,0,3)
		copy.rotate_y(PI/2.)
		ok=ok and index.point("test").is_equal_approx(Vector3(9,0,1))
		index.register("test",copy)
		ok=ok and not index.require(["missing"]) and index.errors.size()==2
		copy.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	if not ok:push_error("Anchor registry or scene round trip")
	else:print("PASS standalone anchors, scene save/reopen twice, rotation, duplicate and missing IDs")
	quit(int(not ok))
