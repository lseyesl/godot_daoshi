extends SceneTree
## Convert offline buffers into native indexed ArrayMesh LODs. The scene retains
## its own collisions, sockets, ownership and gameplay metadata.
const ROOT="res://scenes/parts/props/"
func _initialize():
	var folder=OS.get_cmdline_user_args()[0]
	var catalog=JSON.parse_string(FileAccess.get_file_as_string(folder+"/props.json"))
	var library=Resource.new()
	for id in catalog:
		var source=folder+"/"+id
		var insert=catalog[id].get("insert",false)
		var texture
		if not insert:
			var image=Image.create_from_data(256,128,false,Image.FORMAT_RGB8,FileAccess.get_file_as_bytes(source+".rgb"))
			image.generate_mipmaps()
			texture=ImageTexture.create_from_image(image)
		var mesh=ArrayMesh.new()
		mesh.resource_name=id
		for i in int(catalog[id].surfaces):
			var data=FileAccess.open(source+"-%d.bin"%i,FileAccess.READ)
			var n=data.get_32()
			var counts=[data.get_32(),data.get_32(),data.get_32()]
			var st=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for j in n:
				var pos=Vector3(data.get_float(),data.get_float(),data.get_float())
				st.set_normal(Vector3(data.get_float(),data.get_float(),data.get_float()))
				st.set_uv(Vector2(data.get_float(),data.get_float()))
				st.set_color(Color(data.get_float(),data.get_float(),data.get_float()))
				st.add_vertex(pos)
			var arrays=st.commit_to_arrays()
			arrays[Mesh.ARRAY_INDEX]=data.get_buffer(counts[0]*4).to_int32_array()
			var lods={}
			for k in [1,2]:
				lods[[0.,.022,.054][k]]=data.get_buffer(counts[k]*4).to_int32_array()
			if insert:
				# Store local vertices and all three index lists for a single batched room.
				var finish=PackedVector2Array()
				finish.resize(n)
				finish.fill(Vector2(1,0))
				library.set_meta(id,[arrays[Mesh.ARRAY_VERTEX],arrays[Mesh.ARRAY_NORMAL],arrays[Mesh.ARRAY_COLOR],finish,[arrays[Mesh.ARRAY_INDEX]]+lods.values()])
				continue
			# Small emissive flames can remain full detail at every distance.
			for distance in lods.keys():
				if lods[distance].size()>=counts[0]:lods.erase(distance)
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
			var paint=StandardMaterial3D.new()
			paint.cull_mode=BaseMaterial3D.CULL_DISABLED
			paint.albedo_texture=texture
			paint.vertex_color_use_as_albedo=true
			paint.vertex_color_is_srgb=true
			paint.roughness=.84 if id=="prop_ceramic_jar" else .91
			if id=="lantern" and i==0:
				paint.resource_name="amber_0"
				paint.albedo_color=Color("e6a34e")
				paint.emission_enabled=true
				paint.emission=Color(1,.7103371,.34285423)
				paint.emission_energy_multiplier=1.0286872
				paint.emission_texture=texture
				paint.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
			mesh.surface_set_material(i,paint)
			if id=="prop_oil_lamp" and i==1:
				paint.emission_enabled=true
				paint.emission=Color(1,.7103371,.34285423)
				paint.emission_energy_multiplier=1.0286872
		if insert:continue
		var file=ROOT+id+".res"
		var scene=ROOT+id+".tscn"
		var text=FileAccess.get_file_as_string(scene)
		var original=load(scene).instantiate()
		var box=original.get_node("Visual").mesh.get_aabb()
		original.free()
		if box.position.distance_to(mesh.get_aabb().position)>.002 or box.end.distance_to(mesh.get_aabb().end)>.002:
			push_error("Unexpected bounds "+id)
			quit(1)
			return
		# Only migrate the single inline mesh layout used by the v01 baseline.
		# Never discard a custom script, inherited root or unrelated subresource.
		if not text.contains(file):
			var start=text.find('[sub_resource type="ArrayMesh"')
			if start<0 or text.count('[sub_resource type="ArrayMesh"')!=1 or text.contains("[ext_resource") or text.count("mesh = ")!=1 or text.left(start).count("[sub_resource")!=text.left(start).count('[sub_resource type="StandardMaterial3D"'):
				push_error("Review scene dependencies before migration: "+scene)
				quit(1)
				return
		if ResourceSaver.save(mesh,file,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
		if not text.contains(file):
			var at=text.find("[sub_resource",text.find("[sub_resource type=\"ArrayMesh\"")+1)
			if at<0:at=text.find("[node ")
			var mesh_line=text.get_slice("mesh = ",1).get_slice("\n",0)
			var header=text.left(text.find("[sub_resource"))
			text=header+'[ext_resource type="ArrayMesh" path="'+file+'" id="painted"]\n\n'+text.substr(at).replace("mesh = "+mesh_line,'mesh = ExtResource("painted")')
			FileAccess.open(scene,FileAccess.WRITE).store_string(text)
		print(id," ",mesh.get_aabb()," ",catalog[id].lod)
	if library.get_meta_list().size()>0:
		var err=ResourceSaver.save(library,"res://scenes/interiors/painted_parts.res",ResourceSaver.FLAG_COMPRESS)
		if err!=OK:
			push_error("Cannot write interior library")
			quit(1)
			return
	quit()
