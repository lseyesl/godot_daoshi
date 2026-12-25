extends RefCounted
## Bound distance from the near edge of each group.
## Keep the skyline, interactables and long bridges independent of detail ranges.
static func tracked(node:Node,root:Node)->bool:
	var current:=node
	while current!=root and current!=null:
		if current.is_in_group("town_collectible") or current.has_meta("collect") or current.has_meta("actor_id"):return true
		current=current.get_parent()
	return false

var vr:=false
var roofs:Array[MeshInstance3D]=[]
var last_eye:=Vector3.INF

func update(eye:Vector3):
	if eye.distance_squared_to(last_eye)<.25:return
	last_eye=eye
	for roof in roofs:
		var full:Mesh=roof.get_meta("full_tiles")
		var box:AABB=roof.global_transform*roof.custom_aabb
		var nearest=eye.clamp(box.position,box.end)
		var detailed=roof.mesh==full
		# Measure from the closest edge, preserving the full neighbouring street.
		var reach=23. if detailed else 19.
		if vr:reach=19.2 if detailed else 16.2
		if (nearest.distance_squared_to(eye)<reach*reach)!=detailed:
			roof.mesh=roof.get_meta("distant_tiles") if detailed else full

func bind(town):
	var viewport:Viewport=town.get_viewport()
	vr=town.player.xr!=null
	if vr:
		var previous=viewport.mesh_lod_threshold
		viewport.mesh_lod_threshold=maxf(previous,2.)
		town.tree_exiting.connect(func():viewport.mesh_lod_threshold=previous,CONNECT_ONE_SHOT)
	if not viewport.use_occlusion_culling and DisplayServer.get_name()!="headless":
		viewport.use_occlusion_culling=true
		town.tree_exiting.connect(func():viewport.use_occlusion_culling=false,CONNECT_ONE_SHOT)
	var streets=town.get_node("Town/Terraces")
	for root in [town.get_node("Valley"),town.town,town.get_node("StaticVisualBatches")]:
		for node in root.find_children("*","GeometryInstance3D",true,false):
			if not node.visible or node.visibility_range_end>0.:continue
			if not (node is MeshInstance3D or node is MultiMeshInstance3D):continue
			if tracked(node,root):continue
			if node.has_meta("distant_tiles"):roofs.append(node)
			var box:AABB=node.custom_aabb if node.has_meta("distant_tiles") else node.get_aabb()
			if node is MultiMeshInstance3D and not box.has_surface():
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
			# Individual yard props and moving joinery behind several blocks.
			# Large structural batches, foliage and gameplay targets keep their own ranges.
			if span<4. and streets.is_ancestor_of(node):
				range_m=34.
			if node.has_meta("master_kind") or (node is MeshInstance3D and node.mesh and node.mesh.has_meta("tree_recipe")):
				range_m=86.
			if vr and span<6.:range_m*=.72
			node.visibility_range_end=range_m+span*.5
			node.visibility_range_end_margin=3.
	# Lighting can sample the camera before the roof cells are registered.
	last_eye=Vector3.INF
	var observer=viewport.get_camera_3d()
	if observer:update(observer.global_position)
