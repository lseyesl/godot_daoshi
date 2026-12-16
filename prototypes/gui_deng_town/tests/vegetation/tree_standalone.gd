extends SceneTree
## Can run in an otherwise empty project with only addons/procedural_trees.
const Plant = preload("res://addons/procedural_trees/tree.gd")
func _initialize(): call_deferred("run")

func run():
	var node := Plant.new()
	node.name = "Standalone"
	root.add_child(node)
	node.restore()
	var other := Plant.new()
	other.growth = node.growth
	node.growth.height = 7.25
	if other.growth.height==7.25: return fail("shared profile")
	other.free()
	var marker := Marker3D.new()
	node.add_child(marker)
	marker.owner = node
	node.debug_growth = true
	await physics_frame
	await physics_frame
	if node.mesh==null: return fail("empty")
	var vertices := node.mesh.get_faces()
	var saved := PackedScene.new()
	var filename := "user://test_tree_2.tscn"
	if saved.pack(node)!=OK or ResourceSaver.save(saved,filename)!=OK: return fail("save")
	node.free()
	var copy = ResourceLoader.load(filename,"",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
	root.add_child(copy)
	await physics_frame
	await physics_frame
	if copy.mesh.get_faces()!=vertices or copy.get_child_count(true)!=2: return fail("reopen")
	copy.debug_growth = false
	if copy.get_child_count(true)!=1: return fail("debug geometry leak")
	copy.growth.radius = .38
	await physics_frame
	await physics_frame
	if copy.mesh.get_faces()==vertices: return fail("resource refresh")
	copy.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(filename))
	print("PASS isolated profile, save, reopen, edit, cleanup")
	quit()

func fail(reason:String):
	push_error(reason)
	quit(1)
