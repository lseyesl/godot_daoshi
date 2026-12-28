extends SceneTree
## Exercise the same production placement and hysteresis as actual play.
const Sites=preload("res://scripts/world/masters/studies/placements.gd")
var failures:=0
var samples:=0

func _initialize():call_deferred("run")

func check(ok:bool,message:String):
	if not ok:
		if failures<10:push_error(message)
		failures+=1

func run():
	var scene=load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	var lod=scene.tree_lod
	var grove=lod.grove
	var count=[0,0,0,0]
	var landmarks=[0,0,0,0]
	var streets=scene.get_node("Town/Terraces")
	for tick in 3:await physics_frame
	lod.strength(1.4)
	check_crowns(grove)
	for tree in grove._trees:
		var kind=tree.get_meta("master_kind")
		count[kind]+=1
		var levels=grove.levels_for(tree)
		var tr=tree.global_transform
		var landmark=Sites.is_landmark(tree)
		if landmark:
			landmarks[kind]+=1
			check(tr.basis.is_equal_approx(Basis.IDENTITY),"Landmark basis")
		check(tree.has_node("TreeHandoff") and is_same(levels,Sites.levels(kind)),"Unshared pack")
		var box=levels[0].custom_aabb
		var gap=INF
		for mesh in levels:
			check(mesh.custom_aabb.is_equal_approx(box) and box.encloses(mesh.get_aabb().grow(.55)),"Wind envelope")
			if kind==0 and landmark:
				gap=minf(gap,rock_gap(tree.get_world_3d().direct_space_state,mesh,tr))
			else:
				gap=minf(gap,clearance(streets.plots,mesh,tr))
		check(gap>(.3 if kind==0 and landmark else .55) and (not landmark or gap<INF),"Insufficient clearance at "+str(tr.origin)+" gap "+str(gap))
		if count[kind]==1:
			var brushes=foliage(levels[0])
			check(not brushes.is_empty() and brushes==foliage(levels[1]),"Moving leaf samples differ at close switch")
			print(Sites.Catalog.NAMES[kind], " LOD0/1 foliage corners ",brushes.size())
		if landmark:print("Landmark ",kind," clearance ",gap)
		var bounds=(tr*box).merge(AABB(tr.origin-Vector3(2,0,2),Vector3(4,2,4)))
		walk(grove,tree,levels,bounds)
		check(tree.global_transform==tr,"Tree moved")
	check(landmarks==[1,1,1,1] and count==[39,1,6,3] and grove._trees.size()==49 and lod.entries.size()==12,"Tree census")
	print("Town trees ",count," samples ",samples," failures ",failures)
	scene.queue_free()
	await process_frame
	# Allow the dummy mixer to release the town ambience before shutdown.
	OS.delay_msec(350)
	quit(int(failures>0))

# Verify position, atlas samples, lighting and wind mask of every triangle
# corner independently of indexing and simplification of the bark.
func foliage(mesh:ArrayMesh)->Array:
	var a=mesh.surface_get_arrays(0)
	var result=[]
	for i in a[Mesh.ARRAY_INDEX]:
		if a[Mesh.ARRAY_TEX_UV2][i].x==4.:
			result.append([a[Mesh.ARRAY_VERTEX][i],a[Mesh.ARRAY_TEX_UV][i],a[Mesh.ARRAY_TEX_UV2][i],a[Mesh.ARRAY_COLOR][i]])
	return result

# Static probes on the uphill side. Do not count the buried roots.
func rock_gap(space:PhysicsDirectSpaceState3D,mesh,tr)->float:
	var gap=INF
	var seen={}
	for v in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if v.x<.27 or v.y<1. or seen.has(v):continue
		seen[v]=true
		var p=tr*v
		var query=PhysicsRayQueryParameters3D.create(p+Vector3.UP*12.,p-Vector3.UP*9.)
		var hit=space.intersect_ray(query)
		if hit:gap=minf(gap,p.y-hit.position.y)
	return gap

static func clearance(plots,mesh,tr)->float:
	var gap=INF
	var bounds=tr*mesh.custom_aabb
	var region=Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z).grow(2.)
	var points=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for poly in plots:
		var rect=Rect2(poly[0],Vector2.ZERO)
		for corner in poly:rect=rect.expand(corner)
		if not region.intersects(rect):continue
		for v in points:
			var p=tr*v
			var xz=Vector2(p.x,p.z)
			if Geometry2D.is_point_in_polygon(xz,poly):return 0.
			for i in 4:
				gap=minf(gap,xz.distance_to(Geometry2D.get_closest_point_to_segment(xz,poly[i],poly[(i+1)%4])))
	return gap

func walk(grove,tree,levels,box:AABB):
	var direction=Vector3.BACK
	var edge=Vector3(box.get_center().x,tree.global_position.y+1.6,box.end.z)
	grove.update_view(edge+direction*42.)
	var fade=tree.get_node("TreeHandoff")
	fade.finish()
	var previous=tree.get_meta("level")
	var nearest=INF
	var seen={}
	var switches=0
	for frame in 841:
		var distance=absf(420-frame)*.1
		var eye=edge+direction*distance
		grove.update_view(eye)
		var level=tree.get_meta("level")
		seen[level]=true
		check(tree.visible and tree.mesh!=null,"Missing visual")
		if distance<7.99:check(level==0,"Close mesh changed")
		if level!=previous:
			nearest=minf(nearest,distance)
			switches+=1
			var pair=levels[mini(previous,level)].get_meta("to_coarser")
			check(tree.mesh==pair and fade.destination==levels[level],"Missing transition")
			previous=level
		# One 10 cm step at walking speed advances the blend by 70 ms.
		if fade.destination:
			var material=tree.get_active_material(0)
			fade.advance(.07)
			check(tree.get_active_material(0)==material,"Wind material changed")
			check(is_equal_approx(material.get_shader_parameter("wind_strength"),1.4),"Wind reset")
		if fade.destination:
			check(tree.mesh!=levels[level] and fade.destination==levels[level],"Inconsistent transition")
		else:
			check(tree.mesh==levels[level],"Unsettled tree")
		samples+=1
	check(seen.size()==4 and switches==6 and nearest>=7.89,"Wrong handoff")
	for i in 3:
		var d=grove.distances[i]
		grove.update_view(edge+direction*(d-.2))
		fade.finish()
		for offset in [.1,-.1,.8,1.9,.2]:
			grove.update_view(edge+direction*(d+offset))
			check(tree.mesh==levels[i],"Boundary chatter")
	# Reverse before the blend completes, then force a cut across two bands.
	grove.update_view(edge)
	fade.finish()
	grove.update_view(edge+direction*10.1)
	fade.advance(fade.DURATION*.25)
	var partial=tree.mesh
	grove.update_view(edge+direction*7.8)
	check(tree.mesh==partial and is_equal_approx(fade.coarse,.25),"Popped on reversal")
	grove.update_view(edge+direction*42.)
	check(tree.mesh==levels[3] and not fade.destination,"Old transition survived camera cut")
	print("Transitions ",switches," nearest ",nearest)

# Test the union of all four rest poses, including mismatched neighbouring
# levels and the triangles used during handoffs. Cards include transparent tips.
func check_crowns(grove):
	var crowns=[]
	for tree in grove._trees:
		var faces:=PackedVector3Array()
		for mesh in grove.levels_for(tree):
			var arrays=mesh.surface_get_arrays(0)
			var uvs=arrays[Mesh.ARRAY_TEX_UV2]
			var vertices=arrays[Mesh.ARRAY_VERTEX]
			for i in arrays[Mesh.ARRAY_INDEX]:
				if uvs[i].x in [4.,5.]:faces.append(tree.global_transform*vertices[i])
		var box:=AABB(faces[0],Vector3.ZERO)
		for point in faces:box=box.expand(point)
		var surface:=TriangleMesh.new()
		check(surface.create_from_faces(faces),"Invalid crown")
		for other in crowns:
			if not box.intersects(other.box):continue
			if crossing(surface,other.faces) or crossing(other.surface,faces):
				check(false,"Crossing canopies at "+str(tree.global_position)+" and "+str(other.base))
		crowns.append({"surface":surface,"box":box,"faces":faces,"base":tree.global_position})

func crossing(surface:TriangleMesh,faces:PackedVector3Array)->bool:
	for i in range(0,faces.size(),3):
		for j in 3:
			if not surface.intersect_segment(faces[i+j],faces[i+(j+1)%3]).is_empty():return true
	return false
