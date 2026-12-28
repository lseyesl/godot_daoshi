extends RefCounted
## Synchronous assembly. Chapters need the finished quarter when super._ready returns.
const Static=preload("baked_static.gd")
const Region=preload("res://addons/story_runtime/region.gd")
const Prop=preload("res://addons/story_runtime/prop.gd")
const AUDIO=preload("res://scripts/town_audio.gd")

static func build(host):
	var quarter=preload("res://scripts/old_streets.gd").new()
	host.hillside.ground_banks(host.get_node("Valley"))
	quarter.name="Terraces"
	quarter.weather=host.weather
	host.town.add_child(quarter)
	host.director.wind_sources=[quarter.wind,host.walk.wind,host.hillside.wind,host.get_node("Valley/NorthLake").wind]
	# Centre, half extent, blend distance, local colour, haze and exposure ratios.
	host.director.zones=[
		[Vector3(-3,1,10),Vector3(4,2,3),6.,Color("302b2c"),.95,1.04],
		[Vector3(-3,1,-8.5),Vector3(2.4,2,2),1.7,Color("946141"),.44,1.1],
		[Vector3(-7,1,-1.45),Vector3(2,2,1.7),1.7,Color("a3a18c"),.62,1.05],
		[Vector3(10,0,-30),Vector3(4,3,4),6.,Color("17383e"),1.32,.98],
		[Vector3(48,9,-34),Vector3(5,6,10),7.,Color("244538"),1.18,.96],
		[Vector3(73,20,-23),Vector3(5,4,4),6.,Color("334874"),1.31,.94],
		[Vector3(136,34,-27),Vector3(3,3,4),2.,Color("7d4028"),.56,1.03]]
	host.regions.inn=Region.new(host.anchors.at("inn.room"),AABB(Vector3(-4.8,-.285,-2.93),AUDIO.INN_ROOM.size))
	host.regions.shop=Region.new(quarter.get_node("PaperLanternWorkshop"),AUDIO.WORKSHOP_ROOM)
	host.regions.hall=Region.new(host.clock.get_parent(),AUDIO.HALL_ROOM)
	host.regions.entry=Region.new(host.anchors.at("town.entry"),AABB(Vector3(-160,-8,-200),Vector3(400,110,200)))
	host.regions.inn.bind_grade(host.director.zones[1],Vector3(-1.32,.965,0))
	host.regions.shop.bind_grade(host.director.zones[2],Vector3(-.25,1,0))
	host.regions.hall.bind_grade(host.director.zones[6],Vector3(0,2,-7))
	host.walk.name="LanternWalk"
	host.town.add_child(host.walk)
	host.threshold=AUDIO.emitter(host,"Threshold",Vector3(.24,.14,-8.5),9.,3.)
	host.regions.inn.follow(host.threshold,Transform3D(Basis.IDENTITY,Vector3(1.92,.105,0)))
	host.threshold.volume_db=-6.
	install_inn_stair(host)
	var cache:Dictionary=quarter.baked.get("static",{})
	var frame=host.get_node("Town/Architecture")
	if not Static.install_inn(frame,host.weather,cache.get("inn",{})):
		host.weather.build_inn(frame)
	host.weather.preset(1)
	batch_static_visuals(host,cache)
	if host.painted_trees:
		host.tree_lod = preload("res://scripts/world/town_trees.gd").install(host)
		host.director.wind_sources.append(host.tree_lod)
	return quarter

static func install_inn_stair(host):
	var frame=host.get_node("Town/Architecture")
	# Move only the original crate clear of the stair approach. Respect editor overrides.
	var crate=host.get_node("Town/Props/crate")
	if crate.position.is_equal_approx(Vector3(-4.65,0,-4.55)):
		crate.position.x=-2.25
	for tile in ["floor_3m12","floor_3m14"]:
		var panel=frame.get_node(tile)
		panel.get_node("Visual").hide()
		panel.get_node("WorldCollision/CollisionShape3D").disabled=true
	var flight=preload("res://addons/building_interiors/loft.gd").new()
	frame.add_child(flight)
	flight.transform=Transform3D(Basis(Vector3.UP,PI),Vector3(-4.5,0,-4))
	var timber=preload("res://scenes/interiors/painted_room.gd").new()
	flight.build(timber,3.,6.)
	preload("res://scenes/interiors/inn_bays.gd").build(flight,timber)
	var surface=MeshInstance3D.new()
	surface.mesh=timber.finish()
	flight.add_child(surface)

static func has_override(model:MeshInstance3D) -> bool:
	for i in model.get_surface_override_material_count():
		if model.get_surface_override_material(i):return true
	return false

static func batch_static_visuals(host,cache:Dictionary) -> void:
	# Keep editable part instances and collisions. Batch repeated static visuals at runtime.
	var cells := {}
	var compact := {}
	var temple=preload("res://scripts/temple_finish.gd").new()
	host.court_echo.setup(host,temple.library)
	for mat in temple.library.values():host.ambience_driver.temple[mat]=mat.get_shader_parameter("dampness")
	var bridge_stone=preload("res://terrain/stone/stone.gd").material(false)
	bridge_stone.vertex_color_use_as_albedo=true
	bridge_stone.vertex_color_is_srgb=true
	bridge_stone.cull_mode=BaseMaterial3D.CULL_DISABLED
	bridge_stone.normal_scale=.36
	host.ambience_driver.bridge=bridge_stone
	var batches := Node3D.new()
	batches.name="StaticVisualBatches"
	host.add_child(batches)
	var inverse := batches.global_transform.affine_inverse()
	Static.install_cells(host,batches,cache,temple.library,compact)
	var baking:bool=host.get_meta("bake_static",false)
	var originals:={}
	if baking:host.set_meta("bake_cells",{})
	for model: MeshInstance3D in host.find_children("Visual","MeshInstance3D",true,false):
		if not model.visible:continue
		var part := model.get_parent() as Node3D
		if Prop.dynamic(part) or not part.has_meta("module_id"):
			continue
		if model.material_override or has_override(model):
			continue
		var id=part.get_meta("module_id")
		var original=model.mesh
		if model.has_meta("master_kind") or (host.painted_trees and original.has_meta("tree_recipe")): continue
		if not compact.has(original):
			compact[original]=preload("res://addons/environment_materials/weather.gd").compact_kit(original)
		model.mesh=compact[original]
		# The arched bridge uses stretched kit meshes. Project mineral grain in world metres.
		if id in ["bridge_span","bridge_rail","bridge_abutment"] and model.mesh!=original:
			model.mesh.surface_set_material(0,bridge_stone)
		if temple.library.has(id) and model.mesh!=original:
			model.mesh.surface_set_material(0,temple.library[id])
			if baking and not part.has_meta("swinging") and not original.resource_path.is_empty():
				originals[model]=original.resource_path
		var point := model.global_position
		var key := "%s_%d_%d" % [id,floori(point.x/18.0),floori(point.z/18.0)]
		if not cells.has(key):
			cells[key]=[]
		cells[key].append(model)
	for key: String in cells:
		var visuals: Array=cells[key]
		if visuals.size()<2:
			continue
		if baking:Static.record(host,key,visuals,inverse,originals)
		var multi := MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=visuals[0].mesh
		multi.instance_count=visuals.size()
		var drawing := MultiMeshInstance3D.new()
		drawing.name=key
		drawing.multimesh=multi
		batches.add_child(drawing)
		for i in range(visuals.size()):
			multi.set_instance_transform(i,inverse*visuals[i].global_transform)
			if visuals[i].get_parent().has_meta("swinging"):
				host.ambience_driver.register_batch(visuals[i],drawing,i)
			visuals[i].hide()
