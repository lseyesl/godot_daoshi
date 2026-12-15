extends RefCounted
const Anchor = preload("anchor.gd")
var nodes := {}
var errors := PackedStringArray()

func register(id:StringName,node:Node3D):
	if id.is_empty() or not node or nodes.has(id):
		errors.append("Missing or duplicate anchor %s"%id)
		return
	nodes[id] = node

func scan(root:Node):
	if root is Anchor:register(root.anchor_id,root)
	elif root is Node3D and root.has_meta("anchor_id"):register(root.get_meta("anchor_id"),root)
	for child in root.get_children():scan(child)

func require(ids:Array):
	for id in ids:
		if not is_instance_valid(nodes.get(id)):errors.append("Missing anchor "+str(id))
	return errors.is_empty()

func at(id:StringName) -> Node3D:
	return nodes[id]

func point(id:StringName,offset:=Vector3.ZERO) -> Vector3:
	return at(id).to_global(offset)

func frame(id:StringName) -> Transform3D:
	return at(id).global_transform

func route(id:StringName) -> Path3D:
	return at(id) as Path3D
