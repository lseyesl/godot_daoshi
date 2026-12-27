extends SceneTree
func _initialize():call_deferred("run")
func run():
	var c=preload("res://scripts/runtime/chronicle.gd").new()
	var t=load("res://scenes/main.tscn").instantiate()
	root.add_child(t)
	await process_frame
	var slot="user://check-"+str(OS.get_process_id())
	# The front end can supply private slots when testing or hosting a session.
	t.set_physics_process(false)
	t.arrived=true
	for id in t.ITEMS:t.found[id]=true
	t.mount_lamp()
	t.clock.hour=22.
	var auto=slot+"-auto"
	c.dirty=true
	c.tick(t,1.,auto)
	assert(not c.dirty and FileAccess.file_exists(auto))
	assert(not t.state.run.has("progress") and not t.state.run.has("origin_scene"))
	t.clock.hour=22.1
	for i in 14:c.tick(t,1.,auto)
	assert(not FileAccess.file_exists(auto+".bak") and c.idle==14.)
	t.exploration.rite.turn(true)
	assert(c.write(t,slot)==OK)
	t.inner.age=0.
	c.tick(t,1.,auto)
	assert(not FileAccess.file_exists(auto+".bak"))
	t.inner.age=-1.
	c.tick(t,1.,auto)
	var check=preload("res://addons/story_runtime/state.gd").new()
	assert(check.load_game(auto) and check.run.progress.hill)
	assert(check.load_game(auto+".bak") and not check.run.progress.hill)
	t.exploration.rite.turn(false)
	assert(t.load_game(auto) and t.exploration.rite.hill)
	assert(c.previous==c.stamp(t))
	t.state.memory.passengers=true
	assert(c.write(t,slot)==OK)
	t.state.memory.erase("passengers")
	assert(c.write(t,slot)==OK)
	var f=FileAccess.open(slot,FileAccess.WRITE)
	f.store_var({})
	f.close()
	assert(c.resume(t,slot) and t.state.memory.has("passengers"))
	assert(c.previous==c.stamp(t) and c.dirty)
	c.tick(t,1.,slot)
	assert(check.load_game(slot) and check.load_game(slot+".bak") and check.memory.passengers)
	# A blocked quarantine path must not destroy the last working backup.
	var quarantine=ProjectSettings.globalize_path(slot+".damaged")
	assert(DirAccess.remove_absolute(quarantine)==OK)
	assert(DirAccess.make_dir_absolute(quarantine)==OK)
	f=FileAccess.open(slot,FileAccess.WRITE)
	f.store_var({})
	f.close()
	assert(c.resume(t,slot))
	t.state.memory.erase("passengers")
	c.tick(t,1.,slot)
	assert(check.load_game(slot) and not check.memory.has("passengers"))
	assert(check.load_game(slot+".bak") and check.memory.passengers)
	t.inner.age=0.
	assert(c.write(t,slot)==ERR_BUSY)
	t.queue_free()
	await process_frame
	var other=load("res://scenes/one_night.tscn").instantiate()
	root.add_child(other)
	await process_frame
	assert(not c.resume(other,slot))
	other.queue_free()
	for suffix in ["",".damaged",".bak","-auto","-auto.bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	for i in 6:await process_frame
	OS.delay_msec(500)
	print("PASS isolated slots, busy guard, backup, custom autosave cadence and lamp turn")
	quit()
