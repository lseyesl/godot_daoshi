@tool
extends MeshInstance3D
## Editable single tree. Rebuild from parameters when opened or instantiated.
const TREE = preload("res://addons/procedural_trees/tree_generator.gd")
const PaintProfile = preload("paint_profile.gd")
const DETAIL = preload("detailed_tree.gd")

@export_enum("山松", "枯槐", "垂柳", "银杏") var species := 0:
	set(value):
		species = value
		refresh()
@export var tree_seed := 460:
	set(value):
		tree_seed = value
		refresh()
@export var colour_seed := 212:
	set(value):
		colour_seed = value
		refresh()
## Static style only. A near Growth profile takes priority.
@export var detailed_style := false:
	set(value):
		detailed_style = value
		refresh()
## Optional, for near Detailed Style without Growth.
@export var paint: PaintProfile:
	set(value):
		if paint and paint.changed.is_connected(refresh):
			paint.changed.disconnect(refresh)
		paint = value
		if paint: paint.changed.connect(refresh)
		refresh()
@export var distant := false:
	set(value):
		distant = value
		refresh()

@export_group("Detailed shape")
## XZ offsets from the first collar, in local metres.
@export var trunk_guide:Curve3D:
	set(value):
		if trunk_guide and trunk_guide.changed.is_connected(refresh):
			trunk_guide.changed.disconnect(refresh)
		trunk_guide = value
		if value: value.changed.connect(refresh)
		refresh()
@export var branch_guide:Curve3D:
	set(value):
		if branch_guide and branch_guide.changed.is_connected(_branch_changed):
			branch_guide.changed.disconnect(_branch_changed)
		branch_guide = value
		if value: value.changed.connect(_branch_changed)
		refresh()
@export_range(0,32) var branch_index := 0:
	set(value):
		branch_index = value
		refresh()
@export_range(0.,1.,.05) var guide_mix := 1.:
	set(value):
		guide_mix = value
		refresh()

func _branch_changed():
	refresh()

const Profile = preload("growth_profile.gd")
const Growth = preload("growth.gd")
@export_group("Near growth • 2.0")
## Empty keeps the 1.0 generator. Assigned resources are copied per tree.
@export var growth: Profile:
	set(value):
		if growth and growth.changed.is_connected(refresh):
			growth.changed.disconnect(refresh)
		growth = value.duplicate(true) if value else null
		if growth:
			growth.changed.connect(refresh)
		refresh()
@export_tool_button("Create / Restore species preset") var reset_preset = restore
@export_tool_button("Rebuild") var rebuild_button = refresh
@export_group("Site")
@export var avoid := false:
	set(value):
		avoid = value
		refresh()
@export_flags_3d_physics var obstacle_mask := 2:
	set(value):
		obstacle_mask = value
		refresh()
@export_range(0.,1.,.01,"suffix:m") var clearance := .12:
	set(value):
		clearance = value
		refresh()
## Local, axis-aligned forbidden volumes. Active even without physics obstacles.
@export var exclusions: Array[AABB] = []:
	set(value):
		exclusions = value
		refresh()
@export var snap_roots := false:
	set(value):
		snap_roots = value
		refresh()
@export_flags_3d_physics var ground_mask := 1:
	set(value):
		ground_mask = value
		refresh()
@export var influence: Node3D:
	set(value):
		influence = value
		refresh()
@export var debug_growth := false:
	set(value):
		debug_growth = value
		if is_inside_tree(): _debug()

var result
var stats := {}
var builds := 0
var _lines: MeshInstance3D
var _last_valid: ArrayMesh

func restore():
	growth = Profile.preset(species)

func _ready() -> void:
	set_physics_process(false)
	refresh()

func refresh() -> void:
	if not is_inside_tree(): return
	if not growth or distant:
		set_physics_process(false)
		result = null
		stats.clear()
		if not growth: _last_valid = null
		var builder = (DETAIL if detailed_style else TREE).new()
		var use_paint = detailed_style and paint != null and not distant
		if detailed_style and not distant:
			builder.tag_parts = use_paint
			builder.trunk_guide = trunk_guide
			builder.branch_guide = branch_guide
			builder.branch_index = branch_index
			builder.guide_mix = guide_mix
		var raw = builder.build(species,tree_seed,colour_seed,distant)
		mesh = paint.finish(raw,species) if use_paint else raw
		_debug()
		update_configuration_warnings()
	else:
		set_physics_process(true)

func _physics_process(_delta: float):
	set_physics_process(false)
	builds += 1
	var start := Time.get_ticks_usec()
	var job := Growth.new()
	var candidate := job.generate(self)
	stats = job.stats
	stats.us = Time.get_ticks_usec()-start
	job.env = null
	if candidate:
		result = job
		_last_valid = candidate
	else:
		push_warning("%s: %s"%[get_path(),stats.error])
	mesh = _last_valid
	_debug()
	update_configuration_warnings()

func _get_configuration_warnings() -> PackedStringArray:
	if not growth: return []
	if distant: return ["Distant 使用 1.0，暂停近景骨架、引导、避障、贴根与调试。"]
	if stats.get("error","")!="":return [stats.error+" · "+("保留上次网格" if mesh else "首次生成失败")]
	if not global_basis.get_scale().is_equal_approx(Vector3.ONE):return ["请使用单位缩放"]
	return []

func _validate_property(property: Dictionary):
	if property.name=="mesh" and growth:
		property.usage &= ~PROPERTY_USAGE_STORAGE

func _debug():
	if is_instance_valid(_lines):
		_lines.free()
	if not debug_growth or not result: return
	var draw := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = true
	mat.render_priority = 100
	draw.surface_begin(Mesh.PRIMITIVE_LINES,mat)
	for part in result.segments:
		draw.surface_set_color([Color.WHITE,Color.YELLOW,Color.CYAN,Color.ORANGE,Color.LIME][part.level])
		draw.surface_add_vertex(part.a)
		draw.surface_add_vertex(part.b)
	draw.surface_set_color(Color.SPRING_GREEN)
	for points in result.roots:
		for i in range(1,points.size()):
			draw.surface_add_vertex(points[i-1])
			draw.surface_add_vertex(points[i])
	draw.surface_set_color(Color.DEEP_SKY_BLUE)
	for axis in 3:
		for i in 64:
			for j in [i,i+1]:
				var unit := Vector3.ZERO
				unit[axis] = cos(j*TAU/64)
				unit[(axis+1)%3] = sin(j*TAU/64)
				draw.surface_add_vertex(result.centre+unit*result.cfg.radii)
	draw.surface_set_color(Color.HOT_PINK)
	var tip: Vector3 = result.bias+Vector3.UP*.6
	var d: Vector3 = result.bias.normalized()
	var cross := d.cross(Vector3.UP if absf(d.y)<.9 else Vector3.RIGHT)
	for v in [Vector3.UP*.6,tip-d*.35+cross*.16,tip-d*.35-cross*.16]:
		draw.surface_add_vertex(v)
		draw.surface_add_vertex(tip)
	for box in exclusions:
		for i in 8:
			for bit in [1,2,4]:
				if not i&bit:
					draw.surface_add_vertex(box.get_endpoint(i))
					draw.surface_add_vertex(box.get_endpoint(i|bit))
	draw.surface_end()
	_lines = MeshInstance3D.new()
	_lines.mesh = draw
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lines,false,Node.INTERNAL_MODE_BACK)
	var label := Label3D.new()
	label.text = "%d segments   %d tris   %d avoid   %d cut   %d queries   %.2f ms  %s"%[stats.segments,stats.triangles,stats.avoidances,stats.pruned,stats.queries,stats.us*.001,stats.limit]
	label.position.y = mesh.get_aabb().end.y+.38
	label.font_size = 30
	label.pixel_size = .004
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	_lines.add_child(label)
