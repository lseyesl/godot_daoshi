extends RefCounted
## Bound distance from the near edge of each group.
## Keep the skyline, interactables and long bridges independent of detail ranges.
static func tracked(node:Node,root:Node)->bool:
	var current:=node
	while current!=root and current!=null:
		if current.is_in_group("town_collectible") or current.has_meta("collect") or current.has_meta("actor_id"):return true
		current=current.get_parent()
	return false

# Terraces bakes both variants in fixed street coordinates. Cache the union
# once for CPU LOD tests. The renderer still uses custom_aabb for occlusion.
class StreetCell:
	var part:MeshInstance3D
	var full:Mesh
	var proxy:Mesh
	var low:Vector3
	var high:Vector3
	var detailed:bool
	func _init(node:MeshInstance3D):
		part=node
		full=node.get_meta("full_tiles")
		proxy=node.get_meta("distant_tiles")
		detailed=node.mesh==full
		var box:=node.global_transform*node.custom_aabb
		low=box.position
		high=box.end

# Both eyes share one mesh. Expand the head-centre test by half the IPD
# plus tracking margin, independent of gaze direction or snap turns.
const EYE_MARGIN:=.06
var vr:=false
var roofs:Array[MeshInstance3D]=[]
var _cells:Array[StreetCell]=[]
var last_eye:=Vector3.INF
var _last_vr:=false
var _safe_motion_squared:=0.

func update(eye:Vector3):
	if vr==_last_vr and eye.distance_squared_to(last_eye)<_safe_motion_squared:return
	last_eye=eye
	_last_vr=vr
	var drop:=19.2+EYE_MARGIN if vr else 23.
	var restore:=16.2+EYE_MARGIN if vr else 19.
	var drop_squared:=drop*drop
	var restore_squared:=restore*restore
	var outermost_full:=0.
	var innermost_proxy:=INF
	for cell in _cells:
		var distance:=eye.distance_squared_to(eye.clamp(cell.low,cell.high))
		var detailed:=distance<(drop_squared if cell.detailed else restore_squared)
		if detailed!=cell.detailed:
			cell.part.mesh=cell.full if detailed else cell.proxy
			cell.detailed=detailed
		if detailed:outermost_full=maxf(outermost_full,distance)
		else:innermost_proxy=minf(innermost_proxy,distance)
	# Distance to a fixed box changes by at most the camera displacement.
	# Skip all cells until a transition is possible. Use the *next* threshold
	# after each switch so a stationary head does not rescan a boundary.
	var slack:=minf(drop-sqrt(outermost_full),sqrt(innermost_proxy)-restore)
	var safe_motion:=maxf(.01 if vr else .5,slack)
	_safe_motion_squared=safe_motion*safe_motion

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
			var street_cell:bool=node.has_meta("distant_tiles")
			if street_cell:
				roofs.append(node)
				_cells.append(StreetCell.new(node))
			var box:AABB=node.custom_aabb if street_cell else node.get_aabb()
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
			node.visibility_range_end=range_m+span*.5+(EYE_MARGIN if vr else 0.)
			node.visibility_range_end_margin=3.
	# Lighting can sample the camera before the roof cells are registered.
	last_eye=Vector3.INF
	var observer=viewport.get_camera_3d()
	if observer:update(observer.global_position)
