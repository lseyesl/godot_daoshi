extends SceneTree
func _initialize():call_deferred("run")
func run():
	var c=preload("res://scripts/runtime/chronicle.gd").new()
	var t=load("res://scenes/main.tscn").instantiate()
	root.add_child(t)
	await process_frame
	var slot="user://check-"+str(OS.get_process_id())
	t.state.memory.passengers=true
	assert(c.write(t,slot)==OK)
	t.state.memory.erase("passengers")
	assert(c.write(t,slot)==OK)
	var f=FileAccess.open(slot,FileAccess.WRITE)
	f.store_var({})
	f.close()
	assert(c.resume(t,slot) and t.state.memory.has("passengers"))
	t.inner.age=0.
	assert(c.write(t,slot)==ERR_BUSY)
	t.queue_free()
	await process_frame
	var other=load("res://scenes/one_night.tscn").instantiate()
	root.add_child(other)
	await process_frame
	assert(not c.resume(other,slot))
	other.queue_free()
	for suffix in [".damaged",".bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	for i in 6:await process_frame
	OS.delay_msec(500)
	print("PASS isolated slots, busy guard, backup")
	quit()
