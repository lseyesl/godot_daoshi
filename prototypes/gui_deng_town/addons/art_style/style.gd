extends RefCounted
## Instance-only overrides. Call restore() before releasing the owner.
var bindings := []
var originals := []
var profile := "low_poly"

func bind(node:GeometryInstance3D, slot:int, id:String):
	if id.is_empty(): return
	# MultiMesh and whole-instance overrides have a single material slot.
	if slot >= 0:
		if not node is MeshInstance3D or node.material_override or not node.mesh or slot >= node.mesh.get_surface_count():
			return
	elif slot != -1:
		return
	bindings.append([node,slot,id])

func bind_library(node:MeshInstance3D):
	if node.material_override:
		bind(node,-1,node.material_override.get_meta("ml_id",""))
	elif node.mesh:
		for i in node.mesh.get_surface_count():
			var mat := node.get_active_material(i)
			if mat: bind(node,i,mat.get_meta("ml_id",""))

func apply_profile(id:String, palette:Dictionary = {}):
	restore()
	if id == "low_poly": return
	for entry in bindings:
		var node = entry[0]
		if not is_instance_valid(node): continue
		var slot:int = entry[1]
		var mat = palette.get(entry[2])
		if not mat is Material: continue
		var old = node.material_override if slot < 0 else node.get_surface_override_material(slot)
		originals.append([node,slot,old,mat])
		if slot < 0: node.material_override = mat
		else: node.set_surface_override_material(slot,mat)
	profile = id

func restore():
	for i in range(originals.size()-1,-1,-1):
		var record = originals[i]
		var node = record[0]
		if not is_instance_valid(node): continue
		var slot:int = record[1]
		if slot < 0:
			if node.material_override == record[3]: node.material_override = record[2]
		elif slot < node.get_surface_override_material_count() and node.get_surface_override_material(slot) == record[3]:
			node.set_surface_override_material(slot,record[2])
	originals.clear()
	profile = "low_poly"
