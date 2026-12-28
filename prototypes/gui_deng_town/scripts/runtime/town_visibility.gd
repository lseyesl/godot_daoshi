extends RefCounted
## Bound distance from the near edge of each group.
## Keep the skyline, interactables and long bridges independent of detail ranges.
static func tracked(node:Node,root:Node)->bool:
	var current:=node
	while current!=root and current!=null:
		if current.is_in_group("town_collectible") or current.has_meta("collect") or current.has_meta("actor_id"):return true
		current=current.get_parent()
	return false

const DistrictStream=preload("district_stream.gd")
var stream:DistrictStream

func pin_details()->bool:
	return not stream or stream.pin_details(_cells)

# Both eyes share one mesh. Expand the head-centre test by half the IPD
# plus tracking margin, independent of gaze direction or snap turns.
const EYE_MARGIN:=.06
var vr:=false
var roofs:Array[MeshInstance3D]=[]
var _cells:Array[DistrictStream.Cell]=[]
var last_eye:=Vector3.INF
var _last_vr:=false
var _safe_motion_squared:=0.

func update(eye:Vector3):
	# Poll even if the camera is stationary or turned around in place.
	if vr!=_last_vr or eye.distance_squared_to(last_eye)>=_safe_motion_squared:
		scan(eye)
	if stream and stream.busy():stream.tick(vr)

func scan(eye:Vector3):
	last_eye=eye
	_last_vr=vr
	var drop:=19.2+EYE_MARGIN if vr else 23.
	var restore:=16.2+EYE_MARGIN if vr else 19.
	var drop_squared:=drop*drop
	var restore_squared:=restore*restore
	var outermost_full:=0.
	var innermost_proxy:=INF
	var streaming:=stream!=null and not stream.pinned
	if streaming:stream.begin_scan(restore)
	for cell in _cells:
		var distance:=eye.distance_squared_to(eye.clamp(cell.low,cell.high))
		var detailed:=distance<(drop_squared if cell.detailed else restore_squared)
		if detailed!=cell.detailed:
			cell.show_detail(detailed)
		if streaming and not cell.path.is_empty():
			cell.distance=distance
			stream.consider(cell)
		if detailed:outermost_full=maxf(outermost_full,distance)
		else:innermost_proxy=minf(innermost_proxy,distance)
	# Distance to a fixed box changes by at most the camera displacement.
	# Skip all cells until a transition is possible. Use the *next* threshold
	# after each switch so a stationary head does not rescan a boundary.
	var slack:=minf(drop-sqrt(outermost_full),sqrt(innermost_proxy)-restore)
	var safe_motion:=maxf(.01 if vr else .5,slack)
	# Reprioritize in-flight work within a metre. A two-metre step
	# otherwise leaves ten metres of headroom before the restore distance.
	if streaming:safe_motion=minf(safe_motion,1. if stream.busy() else 2.)
	_safe_motion_squared=safe_motion*safe_motion

# game.start() can mount the replacement before discarding the old town.
# Keep the viewport settings through both successful and failed handovers.
const USERS:=&"town_visibility_users"
const VR_SLOT=DistrictStream.VR_SLOT

func hold_viewport(town:Node, viewport:Viewport):
	var users:Dictionary=viewport.get_meta(USERS,{})
	if users.is_empty():
		users={"towns":0,"xr":0,"occlusion":viewport.use_occlusion_culling}
		viewport.set_meta(USERS,users)
		if DisplayServer.get_name()!="headless":viewport.use_occlusion_culling=true
	users.towns+=1
	if vr:
		if users.xr==0:
			if viewport.has_meta(VR_SLOT):users.previous_slot=viewport.get_meta(VR_SLOT)
			else:viewport.set_meta(VR_SLOT,0)
			users.threshold=viewport.mesh_lod_threshold
			viewport.mesh_lod_threshold=maxf(users.threshold,2.)
		users.xr+=1
	town.tree_exiting.connect(release_viewport.bind(viewport,vr),CONNECT_ONE_SHOT)

static func release_viewport(viewport:Viewport,was_xr:bool):
	var users:Dictionary=viewport.get_meta(USERS)
	if was_xr:
		users.xr-=1
		if users.xr==0:
			viewport.mesh_lod_threshold=users.threshold
			if users.has("previous_slot"):viewport.set_meta(VR_SLOT,users.previous_slot)
			else:viewport.remove_meta(VR_SLOT)
	users.towns-=1
	if users.towns==0:
		viewport.use_occlusion_culling=users.occlusion
		viewport.remove_meta(USERS)

func bind(town):
	var viewport:Viewport=town.get_viewport()
	vr=town.player.xr!=null
	hold_viewport(town,viewport)
	var streets=town.get_node("Town/Terraces")
	for root in [town.get_node("Valley"),town.town,town.get_node("StaticVisualBatches")]:
		for node in root.find_children("*","GeometryInstance3D",true,false):
			if not node.visible or node.visibility_range_end>0.:continue
			if not (node is MeshInstance3D or node is MultiMeshInstance3D):continue
			if tracked(node,root):continue
			var street_cell:bool=node.has_meta("distant_tiles")
			if street_cell:
				roofs.append(node)
				if node.has_meta("full_path") or node.get_meta("full_tiles")!=node.get_meta("distant_tiles"):
					_cells.append(DistrictStream.Cell.new(node))
				if not stream and node.has_meta("full_path"):
					stream=DistrictStream.new()
					stream.viewport=viewport
					town.tree_exiting.connect(stream.drain,CONNECT_ONE_SHOT)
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
