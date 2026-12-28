extends SceneTree
const Sites=preload("res://scripts/world/masters/studies/placements.gd")
const Catalog=preload('res://scripts/world/masters/catalog.gd')

func _initialize():
	call_deferred("run")

func check_bands(grove):
	# Test exact equality at every transition and camera cuts from any level.
	for previous in [-1,0,1,2,3]:
		for i in grove.distances.size():
			var edge:float=grove.distances[i]
			if previous>=0 and previous<=i:edge+=grove.margin
			assert(grove._select(edge-.001,previous)==i)
			assert(grove._select(edge,previous)==i+1)

func run():
	check_brushes()
	check_pine()
	for enabled in [true,false]:
		var town = preload("res://scenes/main.tscn").instantiate()
		town.painted_trees = enabled
		root.add_child(town)
		town.set_physics_process(false)
		var lod = town.tree_lod
		if enabled:
			check_yards(town.get_node("Town/Terraces"))
			assert(lod in town.director.wind_sources)
			lod.set_process(false)
			var counts=[0,0,0,0]
			var grove=lod.grove
			check_bands(grove)
			for tree in grove._trees:
				var kind=tree.get_meta("master_kind")
				counts[kind]+=1
				var tr=tree.global_transform
				var levels=grove.levels_for(tree)
				var bounds=tr*levels[0].custom_aabb
				bounds=bounds.merge(AABB(tr.origin-Vector3(2,0,2),Vector3(4,2,4)))
				var edge=Vector3(bounds.end.x,bounds.get_center().y,bounds.get_center().z)
				for step in [0,1,2,3,0]:
					var eye=edge+Vector3.RIGHT*[3.,12.,23.,42.][step]
					grove.update_view(eye)
					assert(tree.mesh==levels[step] and tree.global_transform==tr)
					if kind==1:
						check_landmark(tree)
				check_walk(grove,tree,levels,bounds)
			assert(counts==[39,1,6,3],str(counts))
			assert(lod.entries.size()==12 and lod.entries.all(func(e):return e.kind==1))
			var landmark=town.walk.get_node("ScholarTree")
			lod.strength(.43)
			lod.update_view(landmark.global_position)
			assert(landmark.mesh==grove.levels_for(landmark)[0])
			assert(is_equal_approx(landmark.get_active_material(0).get_shader_parameter("wind_strength"),.43))
			print("PASS all 4 levels, wind and positions ",counts," bare ",lod.entries.size())
		else:
			assert(lod==null)
			print("PASS disabled")
		town.queue_free()
		await process_frame
	quit()

func check_brushes():
	const Town=preload("res://scripts/world/town_trees.gd")
	var paint=Town.profile()
	assert(paint.brush_atlas.get_image().has_mipmaps())
	for kind in 4:
		var tree=Town.build(kind,425+kind,0)
		var raw=tree.surface_get_arrays(0)
		var baked=paint.finish(tree,kind)
		var data=baked.surface_get_arrays(0)
		assert(baked.get_surface_count()==1)
		assert(baked.surface_get_material(0).get_shader_parameter("brush_atlas")==paint.brush_atlas)
		var mapped=0
		for i in data[Mesh.ARRAY_VERTEX].size():
			if data[Mesh.ARRAY_TEX_UV2][i].x!=4.:continue
			mapped+=1
			assert(data[Mesh.ARRAY_TEX_UV][i].is_equal_approx(raw[Mesh.ARRAY_TEX_UV][i]))
		assert((mapped>0)==(kind!=Town.Detail.Species.LOCUST))
		var count=baked.get_faces().size()/3
		assert(count<=7000)
		print("Town species ",kind," triangles ",count," mapped vertices ",mapped)
	for i in 12:
		var ridge=Town.ridge(i,212)
		assert(ridge.get_faces().size()/3<=150)
		assert(ridge.surface_get_material(0).get_shader_parameter("atlas")==paint.brush_atlas)
	print("PASS folded branches, atlas UVs and ridge budget")

func check_yards(streets):
	var checked=0
	for tree in streets.find_children("*","MeshInstance3D",false,false):
		if not tree.mesh or not (tree.has_meta("master_kind") or tree.mesh.has_meta("tree_recipe")):continue
		var center=Vector2(tree.position.x,tree.position.z)
		if tree.has_meta("master_kind") and not Sites.legacy:
			# The longest limb may point along the road, away from the roof.
			for level in Sites.levels(tree.get_meta("master_kind")):
				assert(preload("tree_studies.gd").clearance(streets.plots,level,tree.global_transform)>.55)
			checked+=1
			continue
		var radius_sq=0.
		for p in tree.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			radius_sq=maxf(radius_sq,p.x*p.x+p.z*p.z)
		var radius=sqrt(radius_sq)*tree.scale.x
		if tree.has_meta("master_kind"):
			radius=(Sites.radius(tree.get_meta("master_kind"))+.54)*tree.scale.x
		assert(tree.scale.y<=tree.scale.x*1.551)
		for roof in streets.plots:
			assert(not Geometry2D.is_point_in_polygon(center,roof))
			for i in 4:
				var edge=Geometry2D.get_closest_point_to_segment(center,roof[i],roof[(i+1)%4])
				assert(edge.distance_to(center)>radius,"Canopy reaches a roof at "+str(center))
		checked+=1
	assert(checked==11)
	print("PASS canopy clearance for ",checked," street trees")

func check_landmark(tree):
	# The roots are below the eaves and fixed. Reserve sway clearance for
	# the canopy against both oriented footprints, including the rotated east lot.
	var vertices=tree.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for building in preload("res://terrain/plan.gd").BUILDINGS:
		if building.id not in [2,13]:continue
		var lot=preload("res://scenes/interiors/footprint.gd").layout(building)
		for v in vertices:
			var world=tree.global_transform*v
			var local=(Vector2(world.x,world.z)-lot.center).rotated(lot.yaw)
			var gap=(local.abs()-Vector2(lot.w,lot.l)*.5).max(Vector2.ZERO).length()
			assert(gap>(.36 if v.y>1.9 else .05),"Scholar tree hits lot "+str(building.id))

func check_walk(grove,tree,levels,bounds:AABB):
	# Approach, back away, then reverse within the hysteresis band.
	var edge=Vector3(bounds.get_center().x,bounds.get_center().y,bounds.end.z)
	for sample in [[40.,3],[10.1,1],[8.1,1],[7.9,0],[8.1,0],[9.9,0],[10.1,1],[9.9,1],[7.9,0]]:
		grove.update_view(edge+Vector3.BACK*sample[0])
		assert(tree.mesh==levels[sample[1]])
	# Walk through the old root-based switch in both directions at eye height.
	var origin=tree.global_position+Vector3.UP*1.6
	for direction in [Vector3.RIGHT,Vector3.BACK]:
		grove.update_view(origin+direction*45.)
		for i in range(41):
			var distance=5.+absf(20-i)*.2
			grove.update_view(origin+direction*distance)
			assert(tree.mesh==levels[0],"Near tree changed shape at "+str(tree.global_position))

func check_pine():
	var levels=Catalog.load_levels(0)
	var near_tips={}
	for level in 4:
		var mesh=levels[level]
		var indices=mesh.surface_get_array_index_len(0)
		assert(indices>0 and indices/3<=[3600,2200,700,440][level])
		assert(mesh.surface_get_array_len(0)<indices)
		if level>1:continue
		var arrays=mesh.surface_get_arrays(0)
		var tips={}
		for i in mesh.surface_get_array_len(0):
			if arrays[Mesh.ARRAY_TEX_UV2][i].x!=4.:continue
			if arrays[Mesh.ARRAY_COLOR][i].a>.3:continue
			var point=arrays[Mesh.ARRAY_VERTEX][i].snapped(Vector3.ONE*.001)
			tips[point]=arrays[Mesh.ARRAY_TEX_UV][i]
		# Ten fans, 55 brush strokes each, two outer corners per stroke.
		assert(tips.size()==1100)
		if level==0:near_tips=tips
		else:assert(tips==near_tips)
	print("PASS indexed pine budgets and matching LOD0/1 stroke tips")
