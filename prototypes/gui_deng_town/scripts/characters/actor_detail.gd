extends VisibleOnScreenNotifier3D
## Cosmetic only. Never hide the actor root, change schedules or disable collisions.
const Visual = preload("res://addons/character_system/visual.gd")
const CUTS = [5.,11.,20.]
const MARGIN = [.55,1.,1.8]
const PERIOD = [0.,0.,1./24.,1./12.]
var level := 2
var culled := false
var parts: Array[MeshInstance3D] = []
var visual
var budget := 0.
var elapsed := 0.
var unseen := 0.
var saved_mode := -1
var samples := 0
var offset:Vector3
var cane := false
var floor_y := 0.
var has_floor := false
var hero := false
@onready var prop: MeshInstance3D = get_node_or_null("TradeItem")

func _ready():
	var asset = get_parent()
	hero = asset.get_meta("detail_id") == "shen-zhao"
	if not hero:offset = asset.get_meta("grip")
	cane = asset.get_meta("detail_id") == "elder"
	for part in asset.find_children("*","MeshInstance3D",true,false):
		if part.has_meta("actor_lods"):parts.append(part)
	visual = asset.get_parent()
	while visual and not visual is Visual:visual = visual.get_parent()
	if not visual:
		set_process(false)
		set_physics_process(false)
		return
	visibility_changed.connect(release_hidden)
	process_priority = 20
	set_physics_process(cane)
	if prop:
		place_item()
		prop.show()

# Keep rendering the resident mesh while a near bundle is being read. The actor owns
# each request through collection, including exits before the next frame.
const PREFETCH = [8., 15.]
const PREFETCH_ORDER = [1, 0]
const RELEASE = [10., 18.]
var near := {}
var pending := {}
var failed := {}
var wanted := INF

# VR shares one upload slot per viewport. Unserved actors retry using the
# current distance next frame, so a teleport never leaves a stale queue.
const VR_SLOT = &"xr_actor_upload"
func collect():
	for tier in pending.keys():
		var path=pending[tier]
		if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		var bundle=finish_request(tier)
		if not bundle:
			failed[tier]=true
			push_warning("Missing actor tier "+path)
		elif wanted<=RELEASE[tier]:
			near[tier]=bundle
	if pending.is_empty():get_tree().process_frame.disconnect(collect)

func finish_request(tier:int):
	var bundle=ResourceLoader.load_threaded_get(pending[tier])
	pending.erase(tier)
	var viewport=get_viewport()
	if viewport and viewport.has_meta(VR_SLOT):
		viewport.set_meta(VR_SLOT,Engine.get_process_frames()+2)
	return bundle

func _exit_tree():
	if get_tree().process_frame.is_connected(collect):
		get_tree().process_frame.disconnect(collect)
	for tier in pending.keys():finish_request(tier)

func prefetch(distance:float):
	wanted=distance
	# Pending requests use wanted when collected, even if nothing is resident yet.
	if distance>PREFETCH[1] and near.is_empty():return
	# A close spawn only needs LOD0. Keep an existing LOD1 for the return trip,
	# and start a cold LOD1 before crossing the outward switch threshold.
	var close=distance<CUTS[0]-MARGIN[0] and not failed.has(0)
	if close and (near.has(0) or pending.has(0)):return
	var viewport=get_viewport()
	var limited=viewport if viewport and viewport.has_meta(VR_SLOT) else null
	for tier in PREFETCH_ORDER:
		if close and tier==1:continue
		if distance>RELEASE[tier]:
			near.erase(tier)
		if distance>PREFETCH[tier] or near.has(tier) or pending.has(tier) or failed.has(tier):continue
		if limited and (culled or Engine.get_process_frames()<int(limited.get_meta(VR_SLOT))):continue
		var path="res://assets/actors_runtime/%s-%d.res"%[get_parent().get_meta("detail_id"),tier]
		if ResourceLoader.load_threaded_request(path)!=OK:
			failed[tier]=true
			push_warning("Cannot stream "+path)
			continue
		if pending.is_empty():get_tree().process_frame.connect(collect)
		pending[tier]=path
		if limited:limited.set_meta(VR_SLOT,9223372036854775807)
		if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:collect()

func release_hidden():
	if not is_visible_in_tree():
		prefetch(INF)
		select_level(15.)

func select_level(distance:float):
	var next := level
	while next<3 and distance > CUTS[next]+MARGIN[next]:next+=1
	while next>0 and distance < CUTS[next-1]-MARGIN[next-1]:next-=1
	# Keep the visible close mesh while the middle tier finishes loading.
	if next==1 and level==0 and near.has(0) and not near.has(1):return
	while next<2 and not near.has(next):next+=1
	if next == level:return
	for part in parts:
		var weights := PackedFloat32Array()
		for i in part.get_blend_shape_count():weights.append(part.get_blend_shape_value(i))
		var materials: Array[Material] = []
		for i in part.get_surface_override_material_count():materials.append(part.get_surface_override_material(i))
		part.mesh = near[next].get_meta(String(part.name).replace(" ","_")) if next<2 else part.get_meta("actor_lods")[next-2]
		for i in weights.size():part.set_blend_shape_value(i,weights[i])
		for i in materials.size():part.set_surface_override_material(i,materials[i])
	level = next

func cadence(delta:float):
	var player:AnimationPlayer = visual.animation
	var interval:float = .25 if culled else PERIOD[level]
	if not player or not player.is_playing() or interval==0.:
		if saved_mode>=0 and player:
			player.callback_mode_process=saved_mode
			if player.is_playing() and elapsed>0.:player.advance(elapsed)
		saved_mode=-1
		budget=0.
		elapsed=0.
		return
	if saved_mode<0:
		if player.callback_mode_process==AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL:return
		saved_mode=player.callback_mode_process
		player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		elapsed=0.
		return
	elapsed+=delta
	budget+=delta
	if budget+.00001>=interval:
		budget=fmod(budget+.00001,interval)
		player.advance(elapsed)
		samples+=1
		elapsed=0.

func _process(delta):
	if not is_visible_in_tree():return
	var camera = get_viewport().get_camera_3d()
	if not camera:return
	var distance = camera.global_position.distance_to(global_position+Vector3.UP*.9)
	prefetch(distance)
	select_level(distance)
	# The expanded notifier is independent of the surfaces it gates. Require
	# sustained occlusion or frustum exit, restore immediately at the margin.
	if distance<8. or is_on_screen() or DisplayServer.get_name()=="headless":
		unseen=0.
	else:unseen+=delta
	# The viewport culls geometry itself. Delayed notifier events only change
	# playback rate, never visibility, including the first frame around a corner.
	culled=unseen>.26
	# Player physics reads animation phase for jump, stride and footstep timing.
	if hero:return
	cadence(delta)
	if not culled or elapsed==0.:place_item()

func grip()->Vector3:
	var hand:Transform3D=visual.socket_transform("right_hand")
	return hand*offset

func _physics_process(_delta):
	if culled or not is_visible_in_tree() or level>1:
		has_floor=false
		return
	var start=grip()
	var query=PhysicsRayQueryParameters3D.create(start+Vector3.UP*.08,start-Vector3.UP*1.35,1)
	var hit=get_world_3d().direct_space_state.intersect_ray(query)
	has_floor=not hit.is_empty() and hit.normal.y>.62 and absf(hit.position.y-global_position.y)<.54
	if has_floor:floor_y=hit.position.y

func place_item():
	var at=to_local(grip())
	prop.position=at
	if cane:
		var base=to_local(Vector3(global_position.x,floor_y,global_position.z)).y if has_floor else 0.
		prop.scale.y=clampf(at.y-base-.009,.18,1.15)
