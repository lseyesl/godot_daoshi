extends SceneTree
const IDS=preload("res://tools/art_validation/architecture/prop_levels.gd").IDS
var errors=0
func check(ok,msg):
	if not ok:
		push_error(msg)
		errors+=1

func _initialize():call_deferred("run")
func audit(mesh):
	var boxes=[AABB(),AABB(),AABB()]
	var counts=[0,0,0]
	for i in mesh.get_surface_count():
		var raw=mesh._surfaces[i]
		check(raw.has("lods") and raw.lods.size()==4,mesh.resource_name+" missing LOD")
		if not raw.has("lods"):return
		var vertices=mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		for j in 3:
			var buf=raw.index_data if j==0 else raw.lods[2*j-1]
			for offset in range(0,buf.size(),2):
				var index=buf.decode_u16(offset)
				var p=vertices[index]
				if counts[j]==0:boxes[j]=AABB(p,Vector3.ZERO)
				else:boxes[j]=boxes[j].expand(p)
				counts[j]+=1
	for j in [1,2]:
		check(counts[j]<counts[j-1] and counts[j]>0,"invalid reduction")
		check(boxes[0].position.distance_to(boxes[j].position)<.003 and boxes[0].end.distance_to(boxes[j].end)<.003,"unstable bounds "+mesh.resource_name)
	print(mesh.resource_name," indices ",counts)

func run():
	var counts={}
	for id in IDS:
		counts[id]=0
		var part=load("res://scenes/parts/props/"+id+".tscn").instantiate()
		audit(part.get_node("Visual").mesh)
		part.free()
	var scene=load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	for i in 6:await physics_frame
	var streets=scene.get_node("Town/Terraces")
	for n in scene.find_children("Visual","MeshInstance3D",true,false):
		var id=n.get_parent().get_meta("module_id","")
		if str(id).begins_with("lane_lamp_"):id="lantern"
		if not counts.has(id):continue
		counts[id]+=1
		check(n.mesh._surfaces[0].has("lods"),"lost LOD "+str(n.get_path()))
		if id=="prop_handcart":
			var cart=n.get_parent()
			check(cart.has_node("WorldCollision/CollisionShape3D"),"missing cart body")
			for side in [-1,1]:
				var wheel=cart.to_global(Vector3(-.1,0,side*.47))
				var delta=wheel.y-preload("res://scripts/street_profile.gd").ground(Vector2(wheel.x,wheel.z),scene.get_node("Valley"))
				print("wheel clearance ",delta)
				check(absf(delta)<.045,"cart on slope")
			for x in [-.61,0.,.6,1.27]:
				for z in [-.54,0.,.54]:
					var corner=cart.to_global(Vector3(x,0,z))
					var pt=Vector2(corner.x,corner.z)
					check(streets.clear_space(pt,.02),"cart site "+str(pt))
					check(not streets.blocks_approach(pt,Vector2.ZERO),"door approach")
	for key in counts:check(counts[key]>0,"missing "+key)
	print("instances ",counts)
	for node in scene.get_node("StaticVisualBatches").get_children():
		if counts.has(node.multimesh.mesh.resource_name):
			check(node.multimesh.mesh._surfaces[0].has("lods"),"lost batch LOD")
	print("Painted props failures ",errors)
	quit(1 if errors else 0)
