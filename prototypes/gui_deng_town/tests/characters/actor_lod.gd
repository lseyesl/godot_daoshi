extends SceneTree
## Compare the real production mounts against their high-resolution rig and face.
const Resident=preload("res://scripts/characters/resident.gd")
const Visual=preload("res://addons/character_system/visual.gd")
const OUT="res://assets/actors_runtime/"
var catalog={}

func _initialize():call_deferred("run")

func triangles(mesh):
	var count=0
	for j in mesh.get_surface_count():
		var indices=mesh.surface_get_array_index_len(j)
		count+=(indices if indices>0 else mesh.surface_get_array_len(j))/3
	return count

func check_face(mesh,ref):
	assert(mesh.get_blend_shape_count()==24)
	var changed={}
	for surface in mesh.get_surface_count():
		var shapes=mesh.surface_get_blend_shape_arrays(surface)
		var base=mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for i in 24:
			assert(mesh.get_blend_shape_name(i)==ref.get_blend_shape_name(i))
			var points=shapes[i][Mesh.ARRAY_VERTEX]
			for j in points.size():
				var origin=base[j] if mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else Vector3.ZERO
				if points[j].distance_squared_to(origin)>1.e-12:
					changed[i]=true
					break
	assert(changed.size()==24,str(changed.keys()))

func run():
	var ground=StaticBody3D.new()
	var box=CollisionShape3D.new()
	box.shape=BoxShape3D.new()
	box.shape.size=Vector3(10.,.1,10.)
	box.position.y=-.05
	ground.add_child(box)
	root.add_child(ground)
	for id in ["shen-zhao","keeper","ferry-worker","paper-artisan","temple-keeper"]+Resident.IDS:
		var citizen=id in Resident.IDS
		var hero=id=="shen-zhao"
		var source="res://assets/"+("spirits/innkeeper/" if id=="keeper" else ("townsfolk/" if citizen else "spirits/faces/"))+id+".glb"
		if hero:source="res://assets/shen-zhao.glb"
		var original=load(source).instantiate()
		var ref=original.find_child("Skeleton3D",true,false)
		var key="InnkeeperFace" if id=="keeper" else "SpiritFace"
		var face=original.find_child(key,true,false)
		var actor
		var v
		if not citizen:
			actor=Visual.new()
			actor.profile=load("res://characters/"+("innkeeper" if id=="keeper" else id.replace("-","_"))+".tres")
			root.add_child(actor)
			v=actor
		else:
			actor=Resident.new()
			root.add_child(actor)
			assert(actor.setup(id,null,true))
			v=actor.visual
			actor.driver.set_process(false)
			for clip in original.find_child("AnimationPlayer",true,false).get_animation_list():
				assert(v.animation.has_animation(clip))
		v.set_grounding(false)
		assert(v.skin.scene_file_path==OUT+id+".scn")
		var d=v.skin.get_node("Detail")
		assert(d.level==2 and d.near.is_empty())
		var tiers=[]
		for n in 2:
			var path=OUT+id+"-"+str(n)+".res"
			assert(not ResourceLoader.has_cached(path))
			tiers.append(FileAccess.get_sha256(path))
		d.prefetch(26.)
		assert(d.pending.is_empty())
		d.prefetch(14.)
		while not d.pending.is_empty():await process_frame
		assert(d.near.keys()==[1])
		d.prefetch(3.)
		while not d.pending.is_empty():await process_frame
		assert(d.near.size()==2)
		var rig=v.skeleton
		assert(rig.get_bone_count()==ref.get_bone_count())
		for i in ref.get_bone_count():
			assert(rig.get_bone_name(i)==ref.get_bone_name(i))
			assert(rig.get_bone_parent(i)==ref.get_bone_parent(i))
			assert(rig.get_bone_rest(i).is_equal_approx(ref.get_bone_rest(i)))
		if hero:
			var reference=load(OUT+"shen-rig.scn").instantiate()
			assert(reference.find_children("*","MeshInstance3D",true,false).is_empty())
			assert(reference.find_children("*","AnimationPlayer",true,false).is_empty())
			var rest=reference.find_child("Skeleton3D",true,false)
			assert(rest.get_bone_count()==ref.get_bone_count())
			for i in ref.get_bone_count():
				assert(rest.get_bone_name(i)==ref.get_bone_name(i))
				assert(rest.get_bone_global_rest(i).is_equal_approx(ref.get_bone_global_rest(i)))
			reference.free()
		var live=v.skin.find_child(key,true,false)
		for i in 24:live.set_blend_shape_value(i,(i+1)/25.)
		var counts=[]
		if hero:
			assert(d.parts.size()==6 and not d.prop and v.skin.find_child("Bell", true, false))
		else:assert(d.parts.size()==2 and d.prop.visible)
		for n in 4:
			d.select_level([3.,8.,15.,26.][n])
			assert(d.level==n)
			if hero:
				var cloth=v.skin.find_child("Wardrobe",true,false).mesh
				var robes=0
				for surface in cloth.get_surface_count():
					if cloth.surface_get_material(surface).resource_name.begins_with("Blue-grey robe"):
						robes+=1
						assert(cloth.surface_get_format(surface)&Mesh.ARRAY_FORMAT_TEX_UV2)
				assert(robes==1)
			check_face(live.mesh,face.mesh)
			for i in 24:assert(is_equal_approx(live.get_blend_shape_value(i),(i+1)/25.))
			var total=0 if hero else triangles(d.prop.mesh)
			for part in d.parts:
				assert(part.skin.get_bind_count()==face.skin.get_bind_count())
				var base=part.get_meta("actor_lods")[0]
				assert(base.get_surface_count()==part.mesh.get_surface_count())
				for surface in base.get_surface_count():
					# No duplicate atlas uploads when a second bundle arrives.
					var texture=base.surface_get_material(surface).albedo_texture
					assert(part.mesh.surface_get_material(surface).albedo_texture==texture)
					assert(part.get_active_material(surface).albedo_texture==texture)
				total+=triangles(part.mesh)
			counts.append(total)
			assert(total<=[35000,18000,8000,3000][n])
			if n<3:
				for k in 20:
					d.select_level(d.CUTS[n]+(.12 if k%2 else -.12))
					assert(d.level==n)
			if hero:
				var cloth=v.skin.find_child("Wardrobe",true,false).mesh
				var robes=0
				for surface in cloth.get_surface_count():
					if cloth.surface_get_material(surface).resource_name.begins_with("Blue-grey robe"):
						robes+=1
						assert(cloth.surface_get_format(surface)&Mesh.ARRAY_FORMAT_TEX_UV2)
				assert(robes==1)
		assert(v.play_action("walk",0.,1.,true))
		for n in [2,3,4]:
			d.select_level(15. if n==2 else 26.)
			d.culled=n==4
			d.cadence(0.)
			var start=d.samples
			for k in 120:d.cadence(1./60.)
			assert(d.samples-start==[48,24,8][n-2],str(d.samples-start))
		d.culled=false
		d.select_level(3.)
		d.cadence(0.)
		assert(v.animation.callback_mode_process!=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL)
		if id=="elder":
			for action in ["walk","sit"]:
				assert(v.play_action(action,0.,1.,true))
				v.animation.pause()
				v.animation.seek(1.25 if action=="sit" else .2,true)
				actor.position.y=-.43 if action=="sit" else 0.
				for angle in [-.12,0.,.12]:
					ground.rotation.x=angle
					for frame in 3:await physics_frame
					d.place_item()
					var err=ground.to_local(d.prop.to_global(Vector3.DOWN)).y
					print(action," cane ",err)
					assert(d.has_floor and absf(err)<.02)
		catalog[id]={"source":source.trim_prefix("res://"),"source_sha":FileAccess.get_sha256(source),
			"tiers":tiers,"sha":FileAccess.get_sha256(v.skin.scene_file_path),"bones":rig.get_bone_count(),"triangles":counts}
		d.prefetch(26.)
		d.select_level(26.)
		assert(d.near.is_empty() and d.level==3)
		for n in 2:assert(not ResourceLoader.has_cached(OUT+id+"-"+str(n)+".res"))
		print(id," ",counts)
		actor.free()
		original.free()
	if "catalog" in OS.get_cmdline_user_args():
		var file=FileAccess.open(OUT+"catalog.json",FileAccess.WRITE)
		file.store_string(JSON.stringify(catalog,"  ")+"\n")
		file.close()
	assert(FileAccess.get_file_as_string(OUT+"catalog.json")==JSON.stringify(catalog,"  ")+"\n")
	print("PASS actor LOD")
	quit()
