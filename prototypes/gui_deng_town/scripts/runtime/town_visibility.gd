extends RefCounted
## Bound distance from the near edge of each group.
## Keep the skyline, interactables and long bridges independent of detail ranges.
static func tracked(node:Node,root:Node)->bool:
	var current:=node
	while current!=root and current!=null:
		if current.is_in_group("town_collectible") or current.has_meta("collect") or current.has_meta("actor_id"):return true
		current=current.get_parent()
	return false

static func bind(town):
	for root in [town.get_node("Valley"),town.town,town.get_node("StaticVisualBatches")]:
		for node in root.find_children("*","GeometryInstance3D",true,false):
			if not node.visible or node.visibility_range_end>0.:continue
			if not (node is MeshInstance3D or node is MultiMeshInstance3D):continue
			if tracked(node,root):continue
			var box:AABB=node.get_aabb()
			if node is MultiMeshInstance3D:
				var multi:MultiMesh=node.multimesh
				if not multi or not multi.mesh or multi.instance_count==0:continue
				var part=multi.mesh.get_aabb()
				# Headless runs and a newly created MultiMesh can report empty bounds.
				box=multi.get_instance_transform(0)*part
				for i in range(1,multi.instance_count):
					box=box.merge(multi.get_instance_transform(i)*part)
			var span:float=(node.global_transform*box).size.length()
			if span>115.:continue
			var range_m:=34. if span<1.9 else (50. if span<6. else 74.)
			if node is MeshInstance3D and node.mesh and node.mesh.has_meta("tree_recipe"):
				range_m=86.
			node.visibility_range_end=range_m+span*.5
			node.visibility_range_end_margin=3.
