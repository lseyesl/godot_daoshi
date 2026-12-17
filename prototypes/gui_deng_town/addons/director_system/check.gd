extends SceneTree
func _initialize():run.call_deferred()
func run():
	var host=preload("studio.gd").new()
	var place=Node3D.new()
	host.location=PackedScene.new()
	assert(host.location.pack(place)==OK)
	place.free()
	root.add_child(host)
	var id=host.stage.get_instance_id()
	host.reset_stage()
	assert(host.stage.has_meta("director_session") and id!=host.stage.get_instance_id())
	for i in 4:
		host.camera_mode(i)
		assert(host.lens.current and host.lens.global_transform.is_finite())
	host.free()
	print("PASS director")
	quit()
