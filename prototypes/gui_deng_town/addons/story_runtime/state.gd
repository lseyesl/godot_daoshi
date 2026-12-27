extends RefCounted
## Only plain data belongs here. Temporary presentation is never serialized.
const VERSION := 1
var temporary := {}
var run := {}
var memory := {}
var permanent := {}

func reset_cycle():
	temporary.clear()
	run.clear()
	memory.cycle = memory.get("cycle",0)+1

func snapshot() -> Dictionary:
	return {"version":VERSION,"run":run.duplicate(true),"memory":memory.duplicate(true),"permanent":permanent.duplicate(true)}

func restore(data:Dictionary) -> bool:
	if not data.get("version") is int or data.version!=VERSION:return false
	for key in ["run","memory","permanent"]:
		if not data.get(key) is Dictionary:return false
	temporary.clear()
	run = data.run.duplicate(true)
	memory = data.memory.duplicate(true)
	permanent = data.permanent.duplicate(true)
	return true

func save_game(path:String) -> Error:
	return write_snapshot(path, snapshot())

## Synchronously encode an already detached snapshot without cloning it again.
static func write_snapshot(path:String, data:Dictionary) -> Error:
	var f := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f:return FileAccess.get_open_error()
	f.store_var(data)
	f.flush()
	var result := f.get_error()
	f.close()
	if result!=OK:return result
	return DirAccess.rename_absolute(path+".tmp",path)

func load_game(path:String) -> bool:
	var f := FileAccess.open(path,FileAccess.READ)
	if not f:return false
	var data = f.get_var(false)
	return data is Dictionary and restore(data)
