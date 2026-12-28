extends RefCounted
## Only detail meshes of fixed 15 m street cells stream. Collision, shadow
## proxies, occluders, story nodes and operable joinery stay in the scene.
const VR_SLOT = preload("res://scripts/characters/actor_detail.gd").VR_SLOT
const PREFETCH_PAD := 12.
const RETAIN_PAD := 6.

class Cell:
	var part:MeshInstance3D
	var full:Mesh
	var proxy:Mesh
	var low:Vector3
	var high:Vector3
	var detailed:bool
	var path:String
	var distance:=INF
	var pending:=false
	var failed:=false

	func _init(node:MeshInstance3D):
		part=node
		proxy=node.get_meta("distant_tiles")
		path=node.get_meta("full_path","")
		if node.has_meta("full_tiles"):full=node.get_meta("full_tiles")
		detailed=node.mesh==full
		var box:=node.global_transform*node.custom_aabb
		low=box.position
		high=box.end

	func show_detail(wanted:bool):
		# Keep hysteresis even when the requested mesh is still in flight.
		detailed=wanted
		part.mesh=full if wanted and full else proxy

	func install(resource:Resource):
		if not resource is ArrayMesh or resource.get_surface_count()==0 or not part.custom_aabb.grow(.01).encloses(resource.get_aabb()):
			failed=true
			push_warning("Invalid street detail, retaining proxy: "+path)
			return
		full=resource
		part.set_meta("full_tiles",full)
		if detailed:part.mesh=full

	func release():
		if not full:return
		show_detail(false)
		part.remove_meta("full_tiles")
		full=null

var viewport:Viewport
var waiting:Array[Cell]=[]
var pending:Array[Cell]=[]
var pinned:=false
var next_frame:=0
var prefetch_squared:float
var retain_squared:float

func begin_scan(restore:float):
	waiting.clear()
	prefetch_squared=(restore+PREFETCH_PAD)**2
	retain_squared=(restore+PREFETCH_PAD+RETAIN_PAD)**2

func consider(cell:Cell):
	if cell.distance>retain_squared:
		cell.release()
	elif cell.distance<prefetch_squared and not cell.full and not cell.pending and not cell.failed:
		waiting.append(cell)

func busy()->bool:
	return not waiting.is_empty() or not pending.is_empty()

func tick(vr:bool):
	# Many physics steps can share one frame. Do not keep the XR actor
	# slot reserved across a slow disk read. Charge just the current frame.
	var frame:=Engine.get_process_frames()
	if frame<next_frame:return
	var shared:=vr and viewport and viewport.has_meta(VR_SLOT)
	if shared and frame<int(viewport.get_meta(VR_SLOT)):return
	var limit:=1 if vr else 2
	var work:=0
	for i in range(pending.size()-1,-1,-1):
		var cell:=pending[i]
		if ResourceLoader.load_threaded_get_status(cell.path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		var mesh:=ResourceLoader.load_threaded_get(cell.path)
		pending.remove_at(i)
		cell.pending=false
		# A teleport or reversal may have changed the demand before delivery.
		if cell.distance<=retain_squared:cell.install(mesh)
		work+=1
	if work==0:
		for i in limit-pending.size():
			if waiting.is_empty():break
			var cell:=waiting[0]
			for candidate in waiting:
				if candidate.distance<cell.distance:cell=candidate
			waiting.erase(cell)
			if ResourceLoader.load_threaded_request(cell.path,"ArrayMesh")==OK:
				cell.pending=true
				pending.append(cell)
			else:
				cell.failed=true
				push_warning("Cannot stream street detail: "+cell.path)
			work+=1
	next_frame=frame+1
	if shared and work:
		viewport.set_meta(VR_SLOT,next_frame)
		# Leave the next frame free for close characters after a delivery.
		if pending.is_empty():next_frame+=1

func drain():
	for cell in pending:
		ResourceLoader.load_threaded_get(cell.path)
		cell.pending=false
	pending.clear()
	waiting.clear()

## For synchronous validation and fixed-camera capture only.
func pin_details(cells:Array[Cell])->bool:
	pinned=true
	drain()
	var ok:=true
	for cell in cells:
		if not cell.full and not cell.path.is_empty():
			cell.install(ResourceLoader.load(cell.path,"ArrayMesh"))
		if not cell.full:ok=false
	return ok
