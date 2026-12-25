extends RefCounted

## Collect nested modules in root-local space, leaving the source scene intact.
static func collect(root: Node3D, remap: Callable = Callable()) -> Array:
	var bounds := AABB()
	var parts := []
	for instance in root.find_children("*", "MeshInstance3D", true, false):
		if not instance.mesh or not instance.visible:
			continue
		var tr: Transform3D = instance.transform
		var parent = instance.get_parent()
		while parent != root:
			if parent is Node3D:
				tr = parent.transform * tr
			parent = parent.get_parent()
		var box: AABB = tr * instance.get_aabb()
		bounds = box if parts.is_empty() else bounds.merge(box)
		var surface = remap.call(instance.mesh) if remap.is_valid() else instance.mesh
		parts.append([surface, tr])
	return [bounds, parts]
