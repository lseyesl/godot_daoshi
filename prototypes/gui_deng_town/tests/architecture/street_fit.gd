extends SceneTree
const PROFILE=preload("res://scripts/street_profile.gd")
var failures=0

func _initialize():
	call_deferred("run")

func check(ok,message):
	if not ok:
		failures+=1
		push_error(message)

func check_grid(land):
	# Verify hits inside a cell, crossing the negative axis, and the lake slope.
	var grid=PROFILE.Grid.new()
	for base in [Vector2.ZERO, Vector2(-21,-54)]:
		for z in range(-2,3):
			for x in range(-2,3):
				var point:Vector2=base+Vector2(x,z)*.16
				check(PROFILE.surface(point,land,grid)==PROFILE.surface(point,land),"Paving grid changed grade")
	if land.terrain:
		check(grid.cells.size()>1 and grid.cells.size()<50,"Terrain samples did not share cells")
	else:
		check(grid.cells.is_empty(),"Continuous fallback heights must not be snapped")

func run():
	check_eaves(4.46,3.82)
	check_eaves(7.4,5.9)
	var town=preload("res://scenes/main.tscn").instantiate()
	if "fallback" in OS.get_cmdline_user_args():town.get_node("Valley").use_terrain_3d=false
	root.add_child(town)
	for i in 6:await physics_frame
	var land=town.get_node("Valley")
	check_grid(land)
	var streets=town.get_node("Town/Terraces")
	check_turns(streets)
	check_work_bays(streets)
	check(streets.roof_forms.min()>0,"Missing roof profile")
	var bits=Vector3i.ZERO
	var details={"shelf":0,"seal":0,"valance":0}
	var categories=[0,0,0,0,0]
	for i in streets.fronts.size():
		var f=streets.fronts[i]
		categories[f.kind]+=1
		bits+=Vector3i(f.drain_runs,f.shards,f.steps)
		for detail in f.traces:details[detail]+=1
		if f.kind==f.Type.HOME:continue
		for j in streets.plots.size():
			if i!=j:check(Geometry2D.intersect_polygons(f.footprint(f.reach),streets.plots[j]).is_empty(),"Projection crosses neighbouring house")
	for i in streets.projections.size():
		for j in i:check(Geometry2D.intersect_polygons(streets.projections[i],streets.projections[j]).is_empty(),"Overlapping extensions")
	check(categories.min()>0 and bits.x>0 and bits.y>0 and bits.z>0,"Missing architectural treatment")
	check(details.values().min()>0 and "indigo" in streets.roadside.values(),"Missing story traces")
	for kind in ["stores","fuel","pottery","delivery","fish"]:
		check(kind in streets.roadside.values(),"Missing roadside activity "+kind)
	var sheds=streets.roadside.values().filter(func(kind):return kind in ["fuel","stores"])
	check(sheds.size()==6,"Expected four wood sheds and two stores")
	for id in streets.SHEDS:
		var h=streets.homes[id]
		var side=streets.SHEDS[id][0]
		var attached=false
		for p in streets.roadside:
			if streets.roadside[p]!=streets.SHEDS[id][1]:continue
			var local=h.to_local(Vector3(p.x,0,p.y))
			var gap=side*local.x-h.width*.5-.47
			if gap<0 or gap>.12 or local.z<1. or local.z+1.2>h.depth:continue
			attached=true
			if side<0:check(h.sash.position.z-.61>local.z+1.2,"Blocked side window %d"%id)
			for end in [-1.,1.]:
				var post=h.to_global(local+Vector3(side*.31,0,end*.94))
				check(streets.clear_space(Vector2(post.x,post.z),.1),"Shed outside yard %d"%id)
		check(attached,"Detached shed on lot %d"%id)
	# Keep eye-level solid barriers out of the street dressing. House shells
	# have their own collisions beneath their individual dwelling nodes.
	for body in streets.find_children("*","StaticBody3D",false,false):
		for hit in body.get_children():
			if hit is CollisionShape3D and hit.shape is BoxShape3D:
				var size=hit.shape.size
				check(size.y<1.6 or minf(size.x,size.z)>.4 or maxf(size.x,size.z)<1.4,"Freestanding street wall at "+str(body.position))
	print("Roof profiles ",streets.roof_forms," facades ",categories," projections ",streets.projections.size())
	print("Channel segments / shards / steps ",bits," traces ",details)
	var maps=preload("res://terrain/soil/maps.gd").MAPS
	for key in maps:
		check(maps[key].get_width()==1024,"Missing soil "+key)
		if land.terrain and DisplayServer.get_name()!="headless":
			var binding=land.terrain.material.get_shader_param(key)
			print(key," ",binding)
			check(binding!=null and (binding==maps[key].get_rid() if binding is RID else binding==maps[key]),"Unbound "+key)
	for part in ["door","window"]:
		var item=load("res://scenes/parts/joinery/"+part+".tscn").instantiate()
		check(item.mesh.get_aabb().size.z>.16 and item.mesh.get_aabb().size.z<.29,part+" needs relief")
		check(item.mesh.get_aabb().size.y>=item.H,part+" height")
		if part=="window":
			for style in item.Style.values():
				var proxy=item.distant(style)
				check(proxy.surface_get_array_index_len(0)==60,"Fixed window proxy triangle budget")
				var arrays=proxy.surface_get_arrays(0)
				var front=0
				for i in arrays[Mesh.ARRAY_INDEX]:
					if arrays[Mesh.ARRAY_VERTEX][i].z<-.02:
						check(arrays[Mesh.ARRAY_NORMAL][i].z<-.99,"Window trim facing indoors")
						front+=1
				check(front==24,"Missing exterior panels on distant window")
		item.free()
	check(streets.aged.size()==48,"One roof per street house")
	for key in streets.aged:
		var bounds=streets.aged[key]
		check(bounds.size.x<=key.x+.001 and bounds.size.z<=key.y+.001,"Eaves outside plot "+str(key))
		check(bounds.size.x>key.x-.2 and bounds.size.z>key.y-.2,"Short roof "+str(key))
	check(town.visual_budget.pin_details(),"All baked district meshes load")
	var groups=streets.find_children("Roof_*","MeshInstance3D",false,false)
	var total=0
	for group in groups:
		check(group.mesh.surface_get_material(0).cull_mode==BaseMaterial3D.CULL_DISABLED,"Missing roof underside")
		var full=group.get_meta("full_tiles")
		var proxy=group.get_meta("distant_tiles")
		check(proxy.surface_get_array_index_len(0)<full.surface_get_array_index_len(0)*.5,"Roof proxy too dense")
		check(proxy.surface_get_material(0).cull_mode==BaseMaterial3D.CULL_DISABLED,"Missing distant underside")
		var caster=group.get_node("EavesShadow")
		check(caster.mesh==proxy and caster.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,"Incorrect shadow proxy")
		total+=full.surface_get_array_index_len(0)/3
	var eye=groups[0].global_transform*groups[0].get_meta("full_tiles").get_aabb().get_center()
	town.visual_budget.update(eye+Vector3.UP*100.)
	check(groups[0].mesh==groups[0].get_meta("distant_tiles"),"Roof LOD did not simplify")
	town.visual_budget.update(eye)
	check(groups[0].mesh==groups[0].get_meta("full_tiles"),"Roof LOD did not restore")
	check(streets.get_node("SolidWalls").occluder.get_indices().size()>0,"No wall occluders")
	check_occluders(streets)
	check_walk_lod(town.visual_budget)
	check_stereo_lod(town.visual_budget)
	check(groups.size()<30 and total>0 and total==streets.roof_triangles,"Roof merge lost geometry")
	check(streets.door_styles.min()>0 and streets.door_styles.reduce(func(a,b):return a+b)==48,"Door styles")
	check(streets.window_styles.min()>0,"Missing window style")
	check(town.walk.kerb_count>500 and town.walk.leaf_count>500,"Incomplete verge placement")
	print("Roof cells ",groups.size()," triangles ",total," door/window counts ",streets.door_styles,streets.window_styles)
	print("Contacts ",town.walk.kerb_count," kerbs ",town.walk.leaf_count," leaves")
	var contacts=preload("res://scripts/paving_contacts.gd").new(streets.get_node("Paving").mesh)
	var contact=contacts.frame(Vector2(-15.,3.6),Vector2.LEFT,.235)
	check(contact.basis.x.y>.08 and contact.basis.x.y<.2 and contact.basis.is_conformal(),"High lane kerb tilt")
	check(contacts.frame(Vector2(8,-22.5),Vector2.LEFT,.1)==Transform3D.IDENTITY,"Scatter over river")
	var faces=streets.get_node("Paving").mesh.get_faces()
	var market_peak=0.
	var steep=0
	var buried=0
	var peak=0.
	var wrong=0
	var worst=Vector3.ZERO
	for i in range(0,faces.size(),3):
		var a=faces[i]
		var b=faces[i+1]
		var c=faces[i+2]
		var n=(c-a).cross(b-a).normalized()
		if n.y<=0:
			wrong+=1
		var mid=(a+b+c)/3.
		if mid.y<PROFILE.ground(Vector2(mid.x,mid.z),land):buried+=1
		var slope=acos(clampf(n.y,-1.,1.))
		if mid.z< -51. and mid.x< -16.:
			market_peak=maxf(market_peak,rad_to_deg(slope))
		if slope>peak:
			peak=slope
			worst=mid
		if slope>PI/4:steep+=1
	print("Roof plots ",streets.aged.size()," triangles ",faces.size()/3," buried ",buried," inverted ",wrong," steep ",steep," max degrees ",rad_to_deg(peak)," at ",worst)
	print("Apothecary lane peak degrees ",market_peak)
	check(market_peak>0. and market_peak<18.,"Pharmacy bank too steep")
	check(not buried and not wrong and not steep,"Road surface")
	for i in range(100):
		var p=Vector2(-13.-.05*i,4.)
		check(absf(PROFILE.surface(p,land)-PROFILE.surface(p+Vector2.LEFT*.05,land))<.03,"High lane staircase")
	print("Street fit failures ",failures)
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit(int(failures>0))

# Every top edge of a front/rear infill panel must also be an edge
# of an underside triangle. An AABB match alone cannot catch light leaks.
func check_eaves(span,depth):
	var kit=preload("res://scenes/parts/joinery/street_roof.gd")
	var roof=kit.build(span,depth,2,19)
	var vertices=roof.get_faces()
	var plane_z=depth*.5-kit.OVERHANG
	var counts={}
	for i in range(0,vertices.size(),3):
		for j in 3:
			var a=vertices[i+j]
			var b=vertices[i+(j+1)%3]
			if not is_equal_approx(absf(a.z),plane_z) or not is_equal_approx(a.z,b.z):continue
			if minf(a.y,b.y)<0. or absf(a.x-b.x)<.01:continue
			if maxf(absf(a.x),absf(b.x))>span*.5-kit.OVERHANG+.001:continue
			var key=[a,b] if a.x<b.x else [b,a]
			counts[key]=counts.get(key,0)+1
	var seams=0
	for edge in counts:
		# Two underside strips, the vertical tile lip and the wall infill.
		if counts[edge]==4:seams+=1
	check(seams==2*(ceili((span-.18)/.24)-2),"Open eaves on %.2f x %.2f"%[span,depth])

# Look down each former straightaway at walking height from both ends.
# The house shell, not a random tree, should end the view.
func check_turns(streets):
	var lanes=[
		[Vector3(-34.6,4.85,-30),Vector3(-34.65,4.85,1),33,29],
		[Vector3(-33.5,4.8,-40.1),Vector3(-10,1.7,-40.55),25,25],
		[Vector3(2,1.85,18.6),Vector3(-9,1.85,18.6),50,50],
		[Vector3(30.55,2.15,-38),Vector3(30.55,2.15,-24),35,35],
	]
	var space=streets.get_world_3d().direct_space_state
	for line in lanes:
		for end in 2:
			var start:Vector3=line[end]
			var target:Vector3=line[1-end]
			var id:int=line[2+end]
			var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(start,target,1))
			check(not hit.is_empty() and hit.collider==streets.homes[id].shell,"Open sightline or misplaced obstacle at lot %d"%id)
			if hit:print("Sightline ",id," ",snappedf(start.distance_to(hit.position),.1)," m, ",hit.collider.get_path())
	for id in streets.STALLS:
		var h=streets.homes[id]
		var frame=streets.stall_frames[id]
		var offset=h.transform.affine_inverse()*frame.origin
		check(absf(absf(offset.x)-h.width*.5)<.01 and absf(offset.z-1.4)<.01,"Detached stall %d"%id)
		check(offset.z+1.06+.68<h.depth*.5,"Stall across side window %d"%id)
		var corners=PackedVector2Array()
		for corner in [Vector3(-1.06,0,0),Vector3(1.06,0,0),Vector3(1.06,0,-.87),Vector3(-1.06,0,-.87)]:
			var p=frame*corner
			var pt=Vector2(p.x,p.z)
			corners.append(pt)
			check(not streets.blocks_approach(pt,Vector2.ZERO),"Stall obstructs doorway %d"%id)
			for road in streets.PLAN.ROADS:
				for j in range(1,road[2].size()):
					var a=road[2][j-1]
					var b=road[2][j]
					var near=Geometry2D.get_closest_point_to_segment(pt,Vector2(a[0],a[1]),Vector2(b[0],b[1]))
					check(pt.distance_to(near)>road[1]*.5,"Stall reaches %s at %d"%[road[0],id])
		for i in streets.plots.size():
			if streets.fronts[i].id==id:continue
			check(Geometry2D.intersect_polygons(corners,streets.plots[i]).is_empty(),"Stall crosses lot %d"%streets.fronts[i].id)


func check_work_bays(streets):
	var yard=streets.YardWork
	var half=yard.HALF
	for bay in yard.BAYS:
		var box=PackedVector2Array()
		for sign_xy in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			var corner=bay[0]+(half*sign_xy).rotated(-deg_to_rad(bay[1]))
			box.append(corner)
			check(not streets.blocks_approach(corner,Vector2.ZERO),"Door blocked by "+str(bay))
		for road in streets.PLAN.ROADS:
			var points=road[2]
			for i in range(1,points.size()):
				var a=Vector2(points[i-1][0],points[i-1][1])
				var b=Vector2(points[i][0],points[i][1])
				for edge in 4:
					var pair=Geometry2D.get_closest_points_between_segments(a,b,box[edge-1],box[edge])
					check(pair[0].distance_to(pair[1])>=road[1]*.5,"Bay on "+road[0]+str(bay))

# Intersection tests against the actual rasterizer input. Never occlude a view
# through a door or an operable window, even when that leaf starts closed.
func check_occluders(streets):
	var occluder=streets.get_node("SolidWalls").occluder
	var vertices=occluder.get_vertices()
	var indices=occluder.get_indices()
	var holes=0
	for h in streets.homes.values():
		var openings=[h.transform.translated_local(Vector3(h.entry,1.26,0))]
		if h.sash:openings.append((h.transform*h.sash.transform).translated_local(Vector3.DOWN*.63))
		for tr in openings:
			holes+=1
			for s in [-.42,0.,.42]:
				var a=tr*Vector3(s,s,-.25)
				var b=tr*Vector3(s,s,.25)
				for j in range(0,indices.size(),3):
					var hit=Geometry3D.segment_intersects_triangle(a,b,vertices[indices[j]],vertices[indices[j+1]],vertices[indices[j+2]])
					if hit!=null:
						check(false,"Occlusion across opening %d at %s"%[h.lot,hit])
						break
	print("Openings clear of fixed blockers ",holes)

func check_walk_lod(budget):
	var points=[Vector3(-10.55,2.72,-46.72),Vector3(-12.69,2.72,-44.35),
		Vector3(-12.69,1.77,-42.25),Vector3(-12.69,1.77,-40.57),Vector3(-9,1.66,-40.75),Vector3(-9,1.65,-36)]
	var steps=0
	var swaps=0
	var closest=INF
	for part in budget.roofs:
		for key in ["full_tiles","distant_tiles"]:
			check(part.custom_aabb.grow(.001).encloses(part.get_meta(key).get_aabb()),"Unstable bounds "+part.name)
	budget.update(points[0])
	for pass_id in 2:
		for i in range(1,points.size()):
			var count=ceili(points[i-1].distance_to(points[i])/.05)
			for j in range(1,count+1):
				steps+=1
				var eye=points[i-1].lerp(points[i],float(j)/count)
				var previous=budget.roofs.map(func(part):return part.mesh)
				budget.update(eye)
				for k in budget.roofs.size():
					var part=budget.roofs[k]
					var box=part.global_transform*part.custom_aabb
					var distance=eye.distance_to(eye.clamp(box.position,box.end))
					if previous[k]!=part.mesh:
						swaps+=1
						closest=minf(closest,distance)
					if distance<18.4:
						check(part.mesh==part.get_meta("full_tiles"),"Lost close detail "+part.name)
		points.reverse()
	print("Round trip samples ",steps," switches ",swaps," nearest switch ",closest)


func check_stereo_lod(budget):
	var old_mode=budget.vr
	var old_eye=budget.last_eye
	budget.vr=true
	var part=budget.roofs.filter(func(item):return item.name.begins_with("Roof_"))[0]
	var box=part.global_transform*part.custom_aabb
	# At each edge, the eye closer to the cell has crossed the threshold
	# while the head centre is still 3 cm beyond it. Include sub-step motion.
	for side in [Vector3.LEFT,Vector3.RIGHT]:
		var edge=box.get_center()+side*box.size.x*.5
		budget.update(edge+side*25.)
		budget.update(edge+side*16.31)
		check(part.mesh==part.get_meta("distant_tiles"),"Early VR restore outside both eyes")
		budget.update(edge+side*16.23)
		check(part.mesh==part.get_meta("full_tiles"),"VR restore missed nearer eye")
		budget.update(edge+side*19.23)
		check(part.mesh==part.get_meta("full_tiles"),"VR dropped detail for nearer eye")
		budget.update(edge+side*19.31)
		check(part.mesh==part.get_meta("distant_tiles"),"VR retained detail outside both eyes")
	budget.vr=old_mode
	budget.update(old_eye)
