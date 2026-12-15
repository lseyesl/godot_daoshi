extends RefCounted
## Bind effects by metadata rather than child names or surface order.
var sockets:={}
var materials:={}
var source:Node3D

func bind(root:Node3D):
	source=root
	sockets.clear()
	materials.clear()
	for node in [root]+root.find_children("*","Node3D",true,false):
		if node.has_meta("socket_id"):sockets[node.get_meta("socket_id")]=node
		if node is MeshInstance3D and node.mesh:
			for i in node.mesh.get_surface_count():
				var mat=node.get_active_material(i)
				if mat is StandardMaterial3D and mat.emission_enabled:
					var copy=mat.duplicate()
					node.set_surface_override_material(i,copy)
					materials[copy]=copy.emission_energy_multiplier

func point(id:String,fallback:=Vector3.ZERO) -> Vector3:
	if sockets.has(id):return sockets[id].global_position
	return source.to_global(fallback)

func glow(factor:float):
	for mat in materials:mat.emission_energy_multiplier=materials[mat]*maxf(0.,factor)

static func dynamic(node:Node) -> bool:
	while node:
		if node.is_in_group("town_collectible") or node.get_meta("story_dynamic",false):return true
		node=node.get_parent()
	return false
