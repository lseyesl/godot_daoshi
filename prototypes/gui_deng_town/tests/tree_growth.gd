extends SceneTree
const Plant = preload("res://addons/procedural_trees/tree.gd")
const Growth = preload("res://addons/procedural_trees/growth.gd")
const Study = preload("res://examples/vegetation/tree_growth.gd")
var failures := 0
var checks := 0

func check(condition:bool, label:String):
	checks += 1
	if not condition:
		failures += 1
		push_error(label)

func _initialize(): call_deferred("run")

func settle():
	await physics_frame
	await physics_frame
	await process_frame

func sha(data) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(data.to_byte_array())
	return ctx.finish().hex_encode()

# Independent triangle vs AABB separating axis test. No physics server or generator proxies.
func intersects(a:Vector3,b:Vector3,c:Vector3,h:Vector3) -> bool:
	var axes := [Vector3.RIGHT,Vector3.UP,Vector3.BACK,(b-a).cross(c-a)]
	for edge:Vector3 in [b-a,c-b,a-c]:
		for dim in 3:
			axes.append(edge.cross(axes[dim]))
	for axis:Vector3 in axes:
		var extent := h.dot(axis.abs())
		var x := a.dot(axis)
		var y := b.dot(axis)
		var z := c.dot(axis)
		if minf(x,minf(y,z))>extent or maxf(x,maxf(y,z))< -extent:
			return false
	return true

func hits(t,box:AABB) -> int:
	var points:PackedVector3Array = t.mesh.surface_get_arrays(0)[0]
	var total := 0
	var mid := box.get_center()
	for i in range(0,points.size(),3):
		if intersects(points[i]-mid,points[i+1]-mid,points[i+2]-mid,box.size*.5):
			total += 1
	return total

func signature(t):
	return sha(t.mesh.surface_get_arrays(0)[0])

func centroid(t) -> float:
	var sum := 0.
	for c in t.result.centres:sum += c.x
	return sum/maxi(1,t.result.centres.size())

func species(k:int,baseline:Array):
	var legacy := Plant.TREE.new().build(k,460,212).surface_get_arrays(0)
	check([sha(legacy[0]),sha(legacy[3])]==baseline[k],"v1 hash %d"%k)
	var t := Plant.new()
	t.species = k
	t.restore()
	var child := Marker3D.new()
	t.add_child(child)
	root.add_child(t)
	await settle()
	var initial = t.stats.duplicate()
	for p in t.result.centres:
		check(((p-t.result.centre)/t.growth.radii).length()<=1.0001,"crown bounds")
	var wind := StandardMaterial3D.new()
	t.material_override = wind
	var reference = signature(t)
	var palette := sha(t.mesh.surface_get_arrays(0)[3])
	var total := 0
	for i in 10:
		t.refresh()
		await settle()
		total += int(t.stats.us)
		check(signature(t)==reference and sha(t.mesh.surface_get_arrays(0)[3])==palette,"default repeat")
	check(initial.triangles<=Growth.DEFAULT_CAP[k] and initial.triangles==t.mesh.get_faces().size()/3,"default budget")
	t.colour_seed = 173
	await settle()
	check(signature(t)==reference and palette!=sha(t.mesh.surface_get_arrays(0)[3]),"palette")
	check(t.material_override==wind,"material")
	var profile = t.growth
	t.distant = true
	check(t.growth==profile and t.mesh.get_faces()==Plant.TREE.new().build(k,460,173,true).get_faces(),"distant")
	t.distant = false
	await settle()
	check(signature(t)==reference,"resume")
	var n := t.builds
	profile.depth = 1
	profile.probability = 1.
	await settle()
	check(t.builds==n+1,"coalesced")
	var first = t.result.segments.duplicate(true)
	profile.depth = 3
	await settle()
	var parents := {}
	var deepest := 0
	for part in t.result.segments:
		parents[part.id] = part
		deepest = maxi(deepest,part.level)
		if part.parent!="":
			var prev = parents[part.parent]
			check(part.a==prev.b and part.r<=prev.tip+.00001 and part.tip<part.r,"joint "+part.id)
		if part.level==1 and parents[part.parent].level==0:
			check(part.a.y>=profile.height*profile.first_branch,"branch height")
	check(deepest==3 and t.result.segments.slice(0,first.size())==first,"stable depth")
	profile.probability = 0.
	await settle()
	check(t.result.segments==first,"no secondary forks")
	profile.fullness = 0.
	await settle()
	check(t.result.segments==first,"foliage stream")
	profile.depth = 4
	profile.height = 12.
	profile.radius = .6
	profile.radii = Vector3(8,8,8)
	profile.first_branch = .15
	profile.children = 3
	profile.probability = 1.
	profile.length_decay = .85
	profile.radius_decay = .85
	profile.fullness = 1.
	profile.segments = 256
	profile.attempts = 12
	profile.queries = 4096
	t.avoid = true
	var worst := 0
	for i in 20:
		t.tree_seed = 460+i
		t.debug_growth = true
		await settle()
		t.debug_growth = false
		check(t.get_child_count(true)==1 and child.get_parent()==t,"manual child / leaked preview")
		worst = maxi(worst,t.stats.triangles)
		check(t.mesh.get_faces().size()/3<=Growth.MAX_CAP[k] and t.stats.queries<=4096 and t.stats.segments<=256,"max budget")
	n = t.builds
	for i in 60:await physics_frame
	check(n==t.builds and not t.is_physics_processing(),"idle")
	print("PERF ",k," first_us=",initial.us," mean10_us=",total*.1," tris=",initial.triangles," max20=",worst," idle60=",t.builds-n)
	t.free()

func limits():
	var t := Plant.new()
	t.restore()
	t.exclusions.append(AABB(-Vector3.ONE,Vector3.ONE*2))
	root.add_child(t)
	await settle()
	check(not t.mesh and "T1" in t.stats.error and "world" in t.stats.error,"initial failure")
	t.exclusions.clear()
	t.avoid = true
	var body := StaticBody3D.new()
	body.collision_layer = 2
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	body.add_child(hit)
	t.add_child(body)
	t.refresh()
	await settle()
	check(t.mesh!=null and t.stats.error.is_empty(),"exclude own collision")
	t.free()

func batch():
	for kind in 4:
		var group := preload("res://addons/procedural_trees/forest.gd").new()
		var weight := Vector4.ZERO
		weight[kind] = 1.
		group.weights = weight
		group.density = 8.
		group.min_spacing = 0.
		root.add_child(group)
		await settle()
		var total := 0
		var batches := 0
		for item in group.get_children(true):
			check(item is MultiMeshInstance3D,"extra batch node")
			batches += 1
			total += item.multimesh.instance_count
		check(batches<=6 and total>6 and total==group.tree_positions.size(),"six variant cap")
		group.free()

func run():
	await batch()
	await limits()
	var baseline = JSON.parse_string(FileAccess.get_file_as_string("res://tests/tree_v1.json"))
	for k in 4:await species(k,baseline)
	check(intersects(Vector3(-1,0,0),Vector3(1,0,0),Vector3(0,1,0),Vector3(.001,.02,.02)),"thin plane")
	for id in ["courtyard","bank","cliff","avenue"]:
		var demo = load("res://examples/vegetation/tree_"+id+".tscn").instantiate()
		root.add_child(demo)
		var t = demo.plant
		demo.configure(false)
		await settle()
		var original = signature(t)
		var base = t.result.segments.duplicate(true)
		var pos = t.position
		var collisions := hits(t,Study.WALL if id=="courtyard" else Study.ROAD) if id in ["courtyard","avenue"] else 0
		var eaves := hits(t,Study.ROOF) if id=="courtyard" else 0
		if id=="courtyard":
			demo.roof.position.y += 20.
		demo.configure(true)
		await settle()
		print(id," ",t.stats," mean x=",centroid(t)," hits before=",collisions," roof before=",eaves)
		check(t.position==pos and original!=signature(t),"response "+id)
		match id:
			"courtyard":
				var crossed := false
				for part in base:
					if part.a.x>Study.WALL.end.x and part.b.x<Study.WALL.position.x and Study.WALL.intersects_segment(part.a,part.b)!=null:
						crossed = true
				check(crossed and collisions>0 and hits(t,Study.WALL)==0,"through-wall segment")
				check(hits(t,Study.ROOF)>0 and eaves>0,"branches above wall")
				demo.roof.position.y -= 20.
				t.refresh()
				await settle()
				check(hits(t,Study.WALL)==0 and hits(t,Study.ROOF)==0,"thin roof")
				check(hits(t,Study.WALL.grow(.109))==0 and hits(t,Study.ROOF.grow(.109))==0,"wind margin wall")
				print("wall and roof actual hits ",hits(t,Study.WALL)," ",hits(t,Study.ROOF))
				demo.rotation.y = .69
				demo.position.x = 6.
				t.refresh()
				await settle()
				check(hits(t,Study.WALL)==0 and hits(t,Study.ROOF)==0,"world transform")
				var same = signature(t)
				t.refresh()
				await settle()
				check(signature(t)==same,"same site")
				demo.wall.position.x -= 20.
				demo.roof.position.x -= 20.
				t.refresh()
				await settle()
				check(t.result.segments==base and signature(t)==original,"recovery")
			"bank":
				check(centroid(t)>.35 and t.stats.sprays>0,"wet right")
				demo.patch.position.x *= -1.
				demo.field.rebuild()
				t.refresh()
				await settle()
				print("left mean x=",centroid(t))
				check(centroid(t)<-.35,"wet left")
				t.growth.strength = 1.
				await settle()
				print("manual mean x=",centroid(t))
				check(centroid(t)>.35,"guide override")
				var wet_before := sha(t.mesh.surface_get_arrays(0)[3])
				var pose = signature(t)
				t.growth.wet_tint = 0.
				await settle()
				check(signature(t)==pose and sha(t.mesh.surface_get_arrays(0)[3])!=wet_before,"wet tint independence")
				var builds = t.builds
				demo.field.set_rainfall(.85,1.)
				await settle()
				check(t.builds==builds,"shader-only rainfall")
				t.growth.strength = 0.
				demo.field.position.x = -6.5
				t.refresh()
				await settle()
				check(signature(t)==original,"partial coverage")
				t.influence = null
				await settle()
				check(signature(t)==original,"missing influence")
				demo.field.position.x = 0.
				demo.patch.kind = demo.patch.Kind.SHELTER
				demo.field.rebuild()
				t.species = 0
				t.restore()
				t.influence = demo.field
				await settle()
				check(t.result.bias.x>.25,"pine towards higher alpha")
			"cliff":
				check(t.result.roots.size()==6 and centroid(t)>.3,"downhill")
				for chain in t.result.roots:
					check(chain.size()>=4 and chain[-1].y<chain[-1].x*tan(demo.slope),"buried root")
				demo.rotation.y = 1.35
				demo.position = Vector3(11,0,6)
				t.refresh()
				await settle()
				check(centroid(t)>.3 and t.result.roots.size()==6,"rotated")
				demo.lower.position.y -= 9.
				t.refresh()
				await settle()
				check(t.result.roots.size()>0 and t.result.roots.size()<6,"missing floor")
				for chain in t.result.roots:check(chain[-1].x<0,"floating root")
				t.ground_mask = 128
				await settle()
				check(t.result.roots.is_empty(),"no terrain")
			"avenue":
				check(collisions>0 and hits(t,Study.ROAD)==0 and t.stats.fans>0,"avenue")
				check(hits(t,Study.ROAD.grow(.109))==0,"wind margin road")
				demo.variant(1)
				await settle()
				check(t.stats.error.is_empty() and hits(t,Study.ROAD)==0,"volume wins over target")
				demo.variant(0)
				demo.configure(false)
				await settle()
				check(signature(t)==original,"reopen")
				var old = t.mesh
				t.exclusions.append(AABB(Vector3.ONE*-10.,Vector3.ONE*20.))
				t.refresh()
				await settle()
				check(t.mesh==old and "T1" in t.stats.error,"enclosed")
				t.exclusions.clear()
				t.avoid = true
				t.growth.queries = 12
				await settle()
				check(t.stats.limit=="queries" and t.stats.queries==12 and t.stats.segments<=12,"query limit")
		demo.free()
	print("CHECKS ",checks," failures ",failures)
	quit(int(failures>0))
