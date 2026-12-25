extends SceneTree
## Fresh process, no visible scene. Measure actual uploaded albedo formats,
## counting shared texture RIDs once. This excludes driver allocation overhead.
const IDS=["ferry-worker","paper-artisan","temple-keeper","physician","butcher","trader","embroiderer"]

func _initialize():call_deferred("run")

func run():
	var args=OS.get_cmdline_user_args()
	var held=[]
	var seen={}
	var report={}
	var total=0
	for id in IDS:
		var path="res://assets/actors_runtime/"+id+".scn"
		if "baseline" in args:
			path="res://assets/"+("spirits/faces/" if "-" in id else "townsfolk/")+id+".glb"
		var start=Time.get_ticks_usec()
		var scene=load(path)
		var model=scene.instantiate()
		var micros=Time.get_ticks_usec()-start
		held.append(scene)
		var images=[]
		for part in model.find_children("*","MeshInstance3D",true,false):
			for i in part.mesh.get_surface_count():
				var tex=part.get_active_material(i).albedo_texture
				if not tex or seen.has(tex.get_rid()):continue
				seen[tex.get_rid()]=true
				var image=tex.get_image()
				assert(image and not image.is_empty())
				total+=image.get_data_size()
				images.append([image.get_width(),image.get_height(),image.get_format(),image.get_mipmap_count(),image.get_data_size()])
		report[id]={"load_and_instantiate_us":micros,"textures":images}
		print(id," ",report[id])
		model.free()
	report["bytes"]=total
	print("Total ",total)
	var file=FileAccess.open(args[0],FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	quit()
