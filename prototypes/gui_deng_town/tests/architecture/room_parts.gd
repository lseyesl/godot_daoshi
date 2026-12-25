extends SceneTree
## Compare per-home anchors and bodies with a baseline exported by this same probe.
var errors=0

func check(ok,msg):
	if not ok:
		push_error(msg)
		errors+=1

func _initialize():call_deferred("run")

func run():
	var args=OS.get_cmdline_user_args()
	var baseline="baseline" in args
	var town=load("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 8:await physics_frame
	town.set_physics_process(false)
	var homes=town.dwellings
	homes.resources[homes.ROOM]=load(homes.ROOM)
	var summary={}
	for id in homes.RECORDS.LOTS:
		var h=homes.homes[id]
		town.player.global_position=h.to_global(Vector3(0,.21,h.depth*.5))
		homes.advance(town)
		var room=h.content
		var volumes=[]
		for c in room.find_children("*","CollisionShape3D",true,false):
			volumes.append([str(c.transform),str(c.shape.size)])
		for body in [h.desk_contact,h.trace_contact]:
			volumes.append([str(body.transform),str(body.shape.size)])
		var anchors=[str(room.desk),str(room.trace),str(room.lamp.position),str(room.flame.mesh.get_aabb()),room.resident,volumes]
		room.illuminate(false)
		check(not room.flame.visible and not room.lamp.visible,"lamp off %s"%id)
		room.illuminate(true)
		check(room.flame.visible and room.lamp.visible,"lamp on %s"%id)
		var parts=[]
		var triangles=[0,0,0]
		for item in room.get_children():
			if not item is MeshInstance3D or item==room.flame or not item.mesh:continue
			var mesh=item.mesh
			if not baseline and not mesh.has_meta("painted_parts"):continue
			if mesh.has_meta("painted_parts"):parts.append_array(mesh.get_meta("painted_parts"))
			var surface=mesh._surfaces[0]
			var n=surface.index_count/3
			triangles[0]+=n
			if not baseline:
				check(mesh.get_surface_count()==1 and surface.has("lods") and surface.lods.size()==4,"missing room LOD %s"%id)
				if not surface.has("lods"):continue
				for j in [1,2]:
					var values=surface.lods[j*2-1]
					var stride=2 if surface.vertex_count<65536 else 4
					triangles[j]+=values.size()/(stride*3)
		if not baseline:
			check(triangles[0]>triangles[1] and triangles[1]>triangles[2] and triangles[2]>0,"level order %s"%id)
			var trace_id="lot_%02d_%s"%[26 if id==50 else id,room.resident[0]]
			check(trace_id in parts,"missing trace "+trace_id)
			check(parts.any(func(k):return k.begins_with("lamp_")),"missing oil %d"%id)
		summary[str(id)]={"anchors":anchors,"triangles":triangles,"parts":parts}
	print("Rooms ",summary.size()," errors ",errors)
	if args.size():FileAccess.open(args[0],FileAccess.WRITE).store_string(JSON.stringify(summary))
	town.queue_free()
	await process_frame
	quit(int(errors>0))
