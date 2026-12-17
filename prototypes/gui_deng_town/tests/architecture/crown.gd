extends SceneTree
const Roof=preload("res://addons/procedural_roofs/roof.gd")

func _initialize():
	run.call_deferred()

func count(node:Node) -> int:
	var n:=0
	if node is MultiMeshInstance3D:
		n=node.multimesh.instance_count
	for child in node.get_children(true):
		n+=count(child)
	return n

func run():
	var roof=Roof.new()
	root.add_child(roof)
	for i in 5:
		roof.form=i
		roof.crown=0
		await process_frame
		var old:=count(roof)
		roof.crown=[1,3,2,5,4][i]
		await process_frame
		await process_frame
		var current:=count(roof)
		assert(current>old)
		roof.rebuild()
		await process_frame
		assert(current==count(roof))
		roof.crown=0
		await process_frame
		assert(count(roof)==old)
	roof.form=3
	roof.crown=5
	await process_frame
	await process_frame
	var packed:=PackedScene.new()
	assert(packed.pack(roof)==OK)
	var path:="user://roof_crown.tscn"
	assert(ResourceSaver.save(packed,path)==OK)
	var copy=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
	root.add_child(copy)
	await process_frame
	await process_frame
	assert(copy.crown==5 and count(copy)==count(roof))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS crown five forms, restore, double eaves, rebuild, save/reload")
	quit()
