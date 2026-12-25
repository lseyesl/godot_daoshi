extends SceneTree
## Exit immediately after issuing near requests. No process frame to rescue abandoned loads.
func _initialize():call_deferred("run")

func run():
	var actor=preload("res://addons/character_system/visual.gd").new()
	actor.profile=preload("res://characters/shen_zhao.tres")
	root.add_child(actor)
	var detail=actor.skin.get_node("Detail")
	detail.prefetch(14.)
	detail.prefetch(3.)
	var count=detail.pending.size()
	root.remove_child(actor)
	assert(detail.pending.is_empty())
	for tier in 2:
		var path="res://assets/actors_runtime/shen-zhao-%d.res"%tier
		assert(ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE)
	actor.free()
	print("PASS actor exit, collected ",count," pending requests")
	quit()
