extends SceneTree

const AREA = preload("res://scripts/inn_influence.gd")
const WEATHER = preload("res://addons/environment_materials/weather.gd")
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok, message):
	if not ok:
		failures += 1
		push_error(message)

func sample(image:Image,x:float,z:float) -> Color:
	return image.get_pixel(floori((x-AREA.BOUNDS.x)/AREA.STEP),floori((z-AREA.BOUNDS.y)/AREA.STEP))

func run():
	var image = AREA.bake()
	check(sample(image,-3,-9).a < .01,"Interior must be sheltered")
	check(sample(image,0,-8.5).b < sample(image,0,-10).b,"Keep the threshold clear")
	check(sample(image,4,-9).r > sample(image,2,-9).r,"Damp river bank")
	check(sample(image,.42,-10).r > sample(image,.42,-3).r,"Gutter must follow the bend")
	var weather = WEATHER.new(image,AREA.BOUNDS)
	weather.lighting(.25)
	weather.preset(2)
	weather.debug(4)
	var mat = weather.material(0)
	check(mat.get_shader_parameter("night")==.75 and mat.get_shader_parameter("mode")==4,"Late material lighting and debug")
	check(mat.get_shader_parameter("condition")==WEATHER.PRESETS[2],"Late material preset")
	check(mat.get_shader_parameter("detail_tex").resource_path.ends_with("rough_plaster_brick_04_nor_gl.jpg"),"Incorrect plaster normal")
	check(weather.material(3).get_shader_parameter("detail_tex")==null,"Tiles must not inherit stone detail")
	var grass=preload("res://scenes/parts/vegetation/grass.tscn").instantiate()
	var original=grass.get_node("Visual").mesh
	var compact=WEATHER.compact_kit(original)
	check(original.get_surface_count()>1 and compact.get_surface_count()==1,"Grass surface reduction")
	check(compact.get_faces().size()==original.get_faces().size(),"Grass triangles lost")
	check(compact.get_aabb().is_equal_approx(original.get_aabb()),"Grass bounds changed")
	var protected_mesh=original.duplicate()
	var special=original.surface_get_material(0).duplicate()
	special.emission_enabled=true
	protected_mesh.surface_set_material(0,special)
	check(WEATHER.compact_kit(protected_mesh)==protected_mesh,"Protect luminous parts")
	grass.free()
	var scene = preload("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	for i in 6: await physics_frame
	check(scene.sky_light.shadow_enabled and scene.sky_light.directional_shadow_blend_splits,"Sun shadow blending disabled")
	check(scene.sky_light.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,"Unexpected sun shadow budget")
	var stone=scene.get_node("Town/GroundAndWater/bridge_span/Visual").mesh.surface_get_material(0)
	check(stone.uv1_world_triplanar and stone.normal_enabled and stone.vertex_color_use_as_albedo,"Bridge stone projection")
	var slope=scene.get_node("Town/TempleHillside")
	var audio = scene.soundscape.mixer
	check(audio.zones.size()==20,"Missing ambient zones")
	for key in ["Fog","Hall","InnUpper"]:
		var bed=audio.get_node(key)
		audio.advance(bed.global_position,1.,.1)
		check(bed in audio.zones and bed.voices.size()==2 and bed.voices[0].playing and bed.voices[0].stream.loop and not bed.voices[1].stream,"Missing localized bed "+key)
	for i in 3:
		audio.advance(audio.zones[i].global_position,1.,.1)
		check(audio.shelter>.99,"Missing inn, workshop or hall mix")
	var hillside = audio.zones.filter(func(zone): return zone.name.begins_with("Hillside"))
	check(hillside.size()==slope.ambience.size(),"Missing hillside zones")
	for i in mini(hillside.size(),slope.ambience.size()):
		var source = slope.ambience[i]
		audio.advance(source.global_position,0.,.1)
		var area = hillside[i]
		check(area.global_position.is_equal_approx(source.global_position) and area.voices[0].playing and not source.playing,"Duplicate or missing hillside sound")
	var terraces=scene.get_node("Town/Terraces")
	check(terraces.grades==[10,19,15,4] and terraces.aged.size()>3,"Incomplete weathering distribution")
	check(terraces.landmarks.size()==4 and scene.walk.has_node("HillShrine") and scene.walk.has_node("Archive"),"Missing regional landmarks")
	check(AREA.gutters().size()>500,"Side streets without drainage")
	check(slope.bamboo.size()==4 and slope.bamboo_cluster(0)==slope.bamboo_cluster(0),"Bamboo variants or caching")
	var arch = scene.get_node("Town/Architecture")
	for building in ["PaperLanternWorkshop","FerryWaitingShelter"]:
		check(scene.has_node("Town/Terraces/"+building+"/StaticFrame"),"Missing frame "+building)
	for key in ["I","D"]:
		var deck=slope.get_node("Deck"+key)
		var boards=deck.multimesh
		check(boards.instance_count==20 and boards.mesh.get_surface_count()==1 and boards.use_colors,"Deck batching "+key)
		check(boards.mesh.material.albedo_texture!=null and boards.mesh.material.vertex_color_use_as_albedo,"Deck grain "+key)
		check(boards.mesh.size.is_equal_approx(Vector3(6.6,.14,.323)),"Deck dimensions "+key)
		# The dummy renderer does not retain MultiMesh transforms.
		if DisplayServer.get_name()=="headless":continue
		for row in boards.instance_count:
			var t=boards.get_instance_transform(row)
			var expected=Vector3(0,-.015-boards.mesh.size.y*.5,(row-9.5)*.33)
			check(t.origin.distance_to(expected)<.001 and t.basis.y.is_equal_approx(Vector3.UP),"Deck placement "+key)
	for bank in [3,6]:
		check(scene.has_node("Town/TempleHillside/FallBank%d"%bank),"Missing waterfall bank")
	var land=scene.get_node("Valley")
	var forest=slope.forest
	var route_count:=0
	var bank_count:=0
	var temple_count:=0
	var gate_count:=0
	slope.wind.strength(.43)
	for tree in forest._trees:
		check(not scene.tree_lod.grove._trees.has(tree),"Double LOD registration "+str(tree.get_path()))
		check(is_equal_approx(tree.get_active_material(0).get_shader_parameter("wind_strength"),.43),"Mountain wind disconnected")
		check(tree.scale.y<=1.79*tree.scale.x,"Pinched mountain canopy "+str(tree.global_position))
		var levels=forest.levels_for(tree)
		check(levels.size()==4 and levels[3].get_faces().size()<levels[0].get_faces().size(),"Mountain LOD chain")
		if tree.name.begins_with("SlopePine"):
			route_count+=1
			var p=tree.global_position
			var gap=slope.field.nearest(Vector2(p.x,p.z),slope.field.trail,true).x
			check(gap>=2.25 and gap-4.85*tree.scale.x>.74,"Trail canopy clearance "+str(p))
			check(absf(land.height(p.x,p.z)-p.y-.18)<.01,"Floating slope tree "+str(p))
		elif tree.name.begins_with("BankPine"):
			bank_count+=1
			var lowest:=INF
			for local in levels[0].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if local.y<1.6:continue
				var point:Vector3=tree.global_transform*local
				lowest=minf(lowest,point.y-land.height(point.x,point.z))
			check(lowest>0.,"Bank crown breaches cliff at %s (%.3f m)"%[tree.global_position,lowest])
		elif tree.name.begins_with("GatePine"):
			gate_count+=1
		elif tree.name=="Visual":
			temple_count+=1
			check(tree.visible and tree.get_parent().has_node("WorldCollision"),"Lost courtyard tree or collision")
	check(temple_count==6 and gate_count==2 and route_count>0 and bank_count==12,"Incomplete mountain planting")
	print("Mountain grove: ",route_count," slope, ",bank_count," bank, ",temple_count+gate_count," court")
	check(slope.bank_roots.size()==12,"Missing bank trees")
	for root_point in slope.bank_roots:
		var floor_y=land.height(root_point.x,root_point.z)
		check(is_finite(floor_y) and absf(floor_y-root_point.y-.27)<.01,"Incorrect bank tree height")
		check(slope.field.nearest(Vector2(root_point.x,root_point.z),slope.field.stream,false).x>1.5,"Tree in stream")
	var sample_tree=forest._trees.back()
	var initial=sample_tree.global_transform
	var bounds=initial*forest.levels_for(sample_tree)[0].custom_aabb
	for step in [[0.,0],[11.,1],[9.,1],[17.,2],[34.,3],[30.,2],[13.,1],[7.,0]]:
		slope.update_groves(bounds.end+Vector3.RIGHT*step[0])
		check(sample_tree.get_meta("level")==step[1],"Mountain tree LOD hysteresis")
		check(sample_tree.global_transform==initial,"Moving mountain tree")
	var gaps=0
	for sample_point in slope.bank_samples:
		var height=land.height(sample_point.x,sample_point.z)
		if not is_finite(height) or sample_point.y>height-.09:gaps+=1
	check(slope.bank_samples.size()>500 and gaps==0,"Waterfall bank base gaps: %d"%gaps)
	for name in ["UpperFalls","LowerFalls"]:
		var mesh=slope.get_node(name).mesh
		check(not slope.get_node(name).impacts.is_empty(),name+" missing rock contact")
		var effects=mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		var kinds={}
		for uv in effects:kinds[int(uv.y)]=true
		check(kinds.has(0) and kinds.has(1) and kinds.has(2),"Jets, foam or spray missing")
	for part in ["LookoutJoinery","LookoutBases","GateFoundation","RuinedTemple/temple_hall_beams/EaveJoinery"]:
		check(slope.has_node(part) and slope.get_node(part).mesh!=null,"Missing hillside joinery "+part)
	var altar=slope.get_node("RuinedTemple/temple_altar/Visual")
	check(altar.mesh==preload("res://assets/temple_altar.res") and altar.mesh.get_surface_count()==1,"Missing single-surface altar")
	check(slope.get_node("RuinedTemple/temple_hall_beams/HallTablet").text.length()>0,"Missing hall tablet")
	for key in ["temple_gate_beams","temple_gate_beams2"]:
		var beam=slope.get_node("RuinedTemple/"+key)
		check(beam.has_node("Inscription") and beam.get_node("Inscription").text.length()>0,"Empty gate plaque")
	for key in ["temple_gate_post","temple_ground","temple_wall_3m","temple_paving_1"]:
		var surface=slope.get_node("RuinedTemple/"+key+"/Visual").mesh.surface_get_material(0)
		check(surface is ShaderMaterial and surface.shader==preload("res://addons/environment_materials/temple.gdshader"),"Missing finish "+key)
	print("Checked ",slope.bank_samples.size()," bank vertices, gaps ",gaps)
	var ids = {}
	for mesh in arch.find_children("InnSurface*","MeshInstance3D",false,false):
		var arrays = mesh.mesh.surface_get_arrays(0)
		for uv in arrays[Mesh.ARRAY_TEX_UV2]:
			ids[int(uv.x)] = true
		check(arrays[Mesh.ARRAY_NORMAL].size()==arrays[Mesh.ARRAY_VERTEX].size(),"Missing normals")
	check(ids.size()>0 and ids.size()==scene.weather.part_paths.size(),"Lost part IDs")
	for id in ids:
		var source = arch.get_node_or_null(scene.weather.part_paths.get(id,""))
		check(source and not source.visible,"Original visual must be hidden")
	for mode in [7,0]:
		scene.set_art_view(mode)
		for material in scene.weather.materials.values():
			check(material.get_shader_parameter("mode")==mode,"Debug mode change")
	if not failures: print("PASS shadows, bridge, bamboo, influence, ceramic, plaster, compact kit, banks, frames, debug and ",ids.size()," architectural parts")
	scene.queue_free()
	await process_frame
	# Let the dummy audio mixer release the ambient Ogg streams before shutdown.
	OS.delay_msec(350)
	quit(1 if failures else 0)
