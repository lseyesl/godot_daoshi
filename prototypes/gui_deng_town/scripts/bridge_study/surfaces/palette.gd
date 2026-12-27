extends Node3D
## The study uses per-instance materials. No edits to shared meshes or weather.
const AREA := AABB(Vector3(-9,-3,-42),Vector3(30,15,27))
enum { PAVING, MASONRY, RAIL, LIME, TILES, TIMBER }
var _paints := {}
var _previous := {}
var _day := 1.

func setup(town):
	var street := town.get_node("Town/Terraces") as Node3D
	# One mesh spans every street. Keep its original material outside the study.
	_paint(street.get_node("Paving"),PAVING)
	_paint(street.get_node("RoadBed"),PAVING)
	for part in town.get_node("Town/GroundAndWater").get_children():
		if part.get_meta("module_id","") == "bridge_span":
			_paint(part.get_node("Visual"),MASONRY)
	for batch in town.get_node("StaticVisualBatches").get_children():
		if batch.name.begins_with("bridge_rail_0_-2"):_paint(batch,RAIL)
		if batch.name.begins_with("bridge_abutment_0_-2"):_paint(batch,MASONRY)
	var shelter := street.get_node("FerryWaitingShelter")
	_paint(shelter.get_node("StaticFrame"),TIMBER)
	_paint(shelter.get_node("temple_gate_roof/Visual"),TILES)
	for part in street.get_children():
		if part is MeshInstance3D and AREA.intersects(part.global_transform * part.get_aabb()):
			if part.name.begins_with("Roof_"):_paint(part,TILES)
			if part.name.begins_with("Joinery_"):_paint(part,TIMBER)
	for parent in [street,town.get_node("Town/LanternWalk")]:
		for part in parent.get_children():
			if not part is MultiMeshInstance3D:continue
			var batch:MultiMesh=part.multimesh
			if not batch or not batch.mesh or batch.mesh.get_surface_count()!=1:continue
			var mat:=batch.mesh.surface_get_material(0)
			var kind:=-1
			if mat is ShaderMaterial and mat.shader==preload("res://addons/environment_materials/surface.gdshader"):
				kind=LIME if mat.get_shader_parameter("family")==0 else MASONRY
			elif batch.use_colors:kind=TIMBER
			elif mat and mat.resource_name.begins_with("tile_"):kind=TILES
			if kind<0:continue
			# Newly created MultiMeshes may not have a valid batch AABB yet.
			for i in batch.instance_count:
				if AREA.intersects(part.global_transform * batch.get_instance_transform(i) * batch.mesh.get_aabb()):
					_paint(part,kind)
					break

func _paint(draw:GeometryInstance3D,kind:int):
	if not _paints.has(kind):
		var paint:=ShaderMaterial.new()
		paint.shader=preload("riverside.gdshader")
		paint.set_shader_parameter("family",kind)
		paint.set_shader_parameter("paper",preload("res://addons/material_library/textures/rough_plaster_brick_04.jpg"))
		paint.set_shader_parameter("daylight",_day)
		_paints[kind]=paint
	if not _previous.has(draw):
		_previous[draw]=[draw.material_override,draw.material_overlay]
	if kind==PAVING:draw.material_overlay=_paints[kind]
	else:draw.material_override=_paints[kind]

func set_hour(hour:float):
	_day=smoothstep(5.,8.,hour)*(1.-smoothstep(17.,20.,hour))
	for paint in _paints.values():paint.set_shader_parameter("daylight",_day)

func _exit_tree():
	for draw in _previous:
		if is_instance_valid(draw):
			draw.material_override=_previous[draw][0]
			draw.material_overlay=_previous[draw][1]
	_previous.clear()
