extends RefCounted
var entries:={}
var errors:=PackedStringArray()

func register(node:Node):
	var id:StringName=node.get_meta("actor_id","")
	if id.is_empty() or entries.has(id):
		errors.append("Missing or duplicate actor "+str(id))
		return
	entries[id]=node

func actor(id:StringName) -> Node3D:
	var result=entries.get(id)
	return result if is_instance_valid(result) else null
