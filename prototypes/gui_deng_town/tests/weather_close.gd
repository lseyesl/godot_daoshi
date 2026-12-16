extends SceneTree
## Exercise the sample's actual close handler while both audio loops are playing.
func _initialize():
	call_deferred("run")

func run():
	var scene = preload("res://examples/architecture/inn_walk.tscn").instantiate()
	root.add_child(scene)
	await create_timer(0.75).timeout
	var controller = scene.get_node("Weather")
	if not controller._streams[0].playing or not controller._streams[1].playing or auto_accept_quit:
		push_error("Sample did not start with weather audio")
		quit(1)
		return
	root.close_requested.emit()
	if controller._streams[0].playing or controller._streams[1].playing:
		push_error("Close did not stop audio")
		quit(1)
		return
	print("PASS sample close stops both active streams")
	await create_timer(2.0).timeout
	quit(1)
