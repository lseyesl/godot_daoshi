extends "verify.gd"
## Run on a clean staging copy after verify.gd. Keep gameplay nodes verbatim.
var installed := 0
var painted := 0

func modules(dir):
	for sub in DirAccess.get_directories_at(dir):
		modules(dir.path_join(sub))
	for file in DirAccess.get_files_at(dir):
		if not file.ends_with(".tscn"):continue
		var id=file.get_basename()
		if not parts.has(id):continue
		var mesh=parts[id]
		parts.erase(id)
		var path=dir.path_join(file)
		var text=FileAccess.get_file_as_string(path)
		if text.contains('id="painted"'):
			painted+=1
			continue
		var scene=load(path).instantiate()
		var old=scene.get_node("Visual").mesh
		assert(old.get_aabb().position.distance_to(mesh.get_aabb().position)<.002,id)
		assert(old.get_aabb().end.distance_to(mesh.get_aabb().end)<.002,id)
		var mats={}
		for i in old.get_surface_count():
			var mat=old.surface_get_material(i)
			mats[mat.resource_name]=mat
		for i in mesh.get_surface_count():
			var key=mesh.surface_get_material(i).resource_name
			if not mats.has(key):push_error("Unknown material "+key+" on "+id)
			else:
				var mat=mats[key].duplicate()
				# Leave the weather batcher's vertex colour channel free.
				var colors=mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
				if colors!=null and not mat.vertex_color_use_as_albedo:
					var sum=Color(0,0,0,0)
					for c in colors:sum+=c
					var tone=sum/float(colors.size())
					mat.albedo_color*=Color(tone.r,tone.g,tone.b,1.)
				mesh.surface_set_material(i,mat)
		scene.free()
		var res=dir.path_join(id+".res")
		mesh.resource_name=id
		assert(ResourceSaver.save(mesh,res,ResourceSaver.FLAG_COMPRESS)==OK,id)
		var start=text.find('[sub_resource type="ArrayMesh"')
		assert(start>=0 and text.count('[sub_resource type="ArrayMesh"')==1 and text.count("mesh = ")==1,id)
		var ref=text.substr(start).get_slice("\n",0).get_slice('id="',1).get_slice('"',0)
		var end=text.find("\n[",start)
		assert(end>start and text.contains('mesh = SubResource("'+ref+'")'),id)
		var header=text.left(start)
		if header.count("[sub_resource")==header.count('[sub_resource type="StandardMaterial3D"'):
			header=header.get_slice("[sub_resource",0)
		var ext='[ext_resource type="ArrayMesh" path="'+res+'" id="carved"]\n'
		header=header.insert(header.find("\n")+1,ext)
		var output=header+text.substr(end).replace('mesh = SubResource("'+ref+'")','mesh = ExtResource("carved")')
		var handle=FileAccess.open(path,FileAccess.WRITE)
		handle.store_string(output)
		handle.close()
		installed+=1

func _initialize():
	if OS.get_cmdline_user_args().has("trees"):
		groves()
		quit()
		return
	for pack in ["town-kit","east-bank-kit","ruined-temple-kit"]:
		var data=inventory(base.path_join("models/"+pack+".glb"))
		for id in data:parts[id]=data[id][0]
	modules("res://scenes/parts")
	modules("res://scenes/temple_parts")
	print("Modules ",installed," painted ",painted)
	assert(parts.is_empty() and installed+painted==125)
	groves()
	print("PASS live models")
	quit()

# Keep indexed joints, UV2 brush IDs, wind alpha and culling envelopes.
# Matching near and middle stroke tips have identical local coordinates.
func groves():
	var total=0
	for dir in ["res://scripts/bridge_study/trees/", "res://scripts/world/masters/baked/"]:
		for file in DirAccess.get_files_at(dir):
			if not file.ends_with(".res"):continue
			var path=dir.path_join(file)
			var item=load(path)
			var levels=item.get_meta("levels")
			for i in levels.size():
				var old=levels[i]
				var mesh=ArrayMesh.new()
				mesh.resource_name=old.resource_name
				for j in old.get_surface_count():
					var arrays=old.surface_get_arrays(j)
					var pos=arrays[Mesh.ARRAY_VERTEX]
					var pigment=arrays[Mesh.ARRAY_COLOR]
					for k in pos.size():
						var p=pos[k]
						var h=smoothstep(.15,5.5,p.y)
						var tip=arrays[Mesh.ARRAY_TEX_UV2]!=null and arrays[Mesh.ARRAY_TEX_UV2][k].x==4.
						if not tip:
							var bend=Vector3(sin(p.z*1.2+p.y*.85),.26*sin(p.x*2.6),cos(p.x*1.4+p.y))
							pos[k]=p+bend*h*.046
						if pigment!=null and not tip:
							pigment[k]*=Color(.92+.08*h,.94+.06*h,.9+.07*h,1.)
					arrays[Mesh.ARRAY_VERTEX]=pos
					arrays[Mesh.ARRAY_COLOR]=pigment
					mesh.add_surface_from_arrays(old.surface_get_primitive_type(j),arrays)
					mesh.surface_set_material(j,old.surface_get_material(j))
				mesh.custom_aabb=old.custom_aabb
				levels[i]=mesh
				total+=1
			item.set_meta("levels",levels)
			assert(ResourceSaver.save(item,path,ResourceSaver.FLAG_COMPRESS)==OK)
	assert(total==24)
	print("Rebuilt ",total," tree levels")
